-- ============================================================================
-- Project Title : Library Management System
-- File          : 04_procedures_functions.sql
-- Purpose       : Stored Functions and Transactional Stored Procedures
-- Target DBMS   : MySQL 8.0
-- ============================================================================

USE JIIT;

DELIMITER $$

-- ============================================================================
-- SECTION 1: STORED FUNCTIONS
-- ============================================================================

DROP FUNCTION IF EXISTS fn_calculate_overdue_fine$$
CREATE FUNCTION fn_calculate_overdue_fine(
    p_due_date    DATE,
    p_return_date DATE
)
RETURNS DECIMAL(8,2)
DETERMINISTIC
NO SQL
BEGIN
    DECLARE v_days_overdue INT DEFAULT 0;
    DECLARE v_daily_rate   DECIMAL(8,2) DEFAULT 10.00;

    IF p_return_date IS NULL OR p_due_date IS NULL THEN
        RETURN 0.00;
    END IF;

    SET v_days_overdue = DATEDIFF(p_return_date, p_due_date);

    IF v_days_overdue > 0 THEN
        RETURN ROUND(v_days_overdue * v_daily_rate, 2);
    END IF;

    RETURN 0.00;
END$$

DROP FUNCTION IF EXISTS fn_member_active_borrow_count$$
CREATE FUNCTION fn_member_active_borrow_count(
    p_member_id INT
)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_count INT DEFAULT 0;

    SELECT COUNT(*)
    INTO v_count
    FROM Book_Issues
    WHERE member_id = p_member_id
      AND issue_status IN ('Issued', 'Overdue');

    RETURN v_count;
END$$

-- ============================================================================
-- SECTION 2: STORED PROCEDURES (WITH TRANSACTIONS)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 2.1 sp_issue_book: Issues a book inside a transaction, fulfills reservation
--     Note: Stock decrement & audit logging are performed by AFTER INSERT trigger
-- ----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_issue_book$$
CREATE PROCEDURE sp_issue_book(
    IN  p_book_id    INT,
    IN  p_member_id  INT,
    IN  p_issue_date DATE,
    IN  p_loan_days  INT,
    OUT p_issue_id   INT,
    OUT p_message    VARCHAR(255)
)
proc_label: BEGIN
    DECLARE v_member_status  VARCHAR(20);
    DECLARE v_expiry_date    DATE;
    DECLARE v_max_books      INT;
    DECLARE v_active_borrows INT;
    DECLARE v_avail_copies   INT;
    DECLARE v_unpaid_fines   DECIMAL(8,2) DEFAULT 0.00;
    DECLARE v_err_msg        VARCHAR(255);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
        ROLLBACK;
        SET p_issue_id = NULL;
        SET p_message = CONCAT('Transaction failed: ', COALESCE(v_err_msg, 'SQL error'));
    END;

    SET p_issue_id = NULL;

    IF p_loan_days IS NULL OR p_loan_days <= 0 THEN
        SET p_message = 'Validation failed: Loan duration must be positive.';
        LEAVE proc_label;
    END IF;

    START TRANSACTION;

    -- Lock and validate Member
    SELECT status, membership_expiry, max_books_allowed
    INTO v_member_status, v_expiry_date, v_max_books
    FROM Members
    WHERE member_id = p_member_id
    FOR UPDATE;

    IF v_member_status IS NULL THEN
        ROLLBACK;
        SET p_message = 'Validation failed: Member ID does not exist.';
        LEAVE proc_label;
    END IF;

    IF v_member_status <> 'Active' OR v_expiry_date < p_issue_date THEN
        ROLLBACK;
        SET p_message = CONCAT('Validation failed: Member is ', v_member_status, ' or membership expired.');
        LEAVE proc_label;
    END IF;

    -- Check unpaid fines threshold
    SELECT COALESCE(SUM(fine_amount), 0.00)
    INTO v_unpaid_fines
    FROM Fines
    WHERE member_id = p_member_id
      AND paid_status = 'Unpaid';

    IF v_unpaid_fines > 500.00 THEN
        ROLLBACK;
        SET p_message = CONCAT('Validation failed: Unpaid fines (', v_unpaid_fines, ') exceed 500.00 limit.');
        LEAVE proc_label;
    END IF;

    -- Check borrow quota
    SET v_active_borrows = fn_member_active_borrow_count(p_member_id);
    IF v_active_borrows >= v_max_books THEN
        ROLLBACK;
        SET p_message = CONCAT('Validation failed: Member reached borrow limit (', v_max_books, ').');
        LEAVE proc_label;
    END IF;

    -- Lock and validate Book availability
    SELECT available_copies
    INTO v_avail_copies
    FROM Books
    WHERE book_id = p_book_id
    FOR UPDATE;

    IF v_avail_copies IS NULL THEN
        ROLLBACK;
        SET p_message = 'Validation failed: Book ID does not exist.';
        LEAVE proc_label;
    END IF;

    IF v_avail_copies <= 0 THEN
        ROLLBACK;
        SET p_message = 'Validation failed: No copies currently available.';
        LEAVE proc_label;
    END IF;

    -- Insert issue record (AFTER INSERT trigger decrements available_copies)
    INSERT INTO Book_Issues (book_id, member_id, issue_date, due_date, issue_status)
    VALUES (p_book_id, p_member_id, p_issue_date, DATE_ADD(p_issue_date, INTERVAL p_loan_days DAY), 'Issued');

    SET p_issue_id = LAST_INSERT_ID();

    -- Fulfill any matching pending reservation
    UPDATE Reservations
    SET reservation_status = 'Fulfilled'
    WHERE book_id = p_book_id
      AND member_id = p_member_id
      AND reservation_status = 'Pending';

    COMMIT;
    SET p_message = CONCAT('Book issued successfully. Issue ID = ', p_issue_id);
END$$

-- ----------------------------------------------------------------------------
-- 2.2 sp_return_book: Returns an issued/overdue book & assesses overdue fine
--     Note: Stock increment & audit logging are performed by AFTER UPDATE trigger
-- ----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_return_book$$
CREATE PROCEDURE sp_return_book(
    IN  p_issue_id      INT,
    IN  p_return_date   DATE,
    OUT p_fine_assessed DECIMAL(8,2),
    OUT p_message       VARCHAR(255)
)
proc_label: BEGIN
    DECLARE v_member_id    INT;
    DECLARE v_due_date     DATE;
    DECLARE v_issue_status VARCHAR(20);
    DECLARE v_err_msg      VARCHAR(255);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
        ROLLBACK;
        SET p_fine_assessed = 0.00;
        SET p_message = CONCAT('Return failed: ', COALESCE(v_err_msg, 'SQL error'));
    END;

    SET p_fine_assessed = 0.00;

    START TRANSACTION;

    SELECT member_id, due_date, issue_status
    INTO v_member_id, v_due_date, v_issue_status
    FROM Book_Issues
    WHERE issue_id = p_issue_id
    FOR UPDATE;

    IF v_issue_status IS NULL THEN
        ROLLBACK;
        SET p_message = 'Return failed: Issue ID not found.';
        LEAVE proc_label;
    END IF;

    IF v_issue_status NOT IN ('Issued', 'Overdue') THEN
        ROLLBACK;
        SET p_message = CONCAT('Return failed: Issue is already ', v_issue_status, '.');
        LEAVE proc_label;
    END IF;

    -- Mark returned (AFTER UPDATE trigger increments Books.available_copies)
    UPDATE Book_Issues
    SET return_date  = p_return_date,
        issue_status = 'Returned'
    WHERE issue_id = p_issue_id;

    -- Calculate and record overdue fine if applicable
    SET p_fine_assessed = fn_calculate_overdue_fine(v_due_date, p_return_date);

    IF p_fine_assessed > 0.00 THEN
        -- Avoid duplicate fine if cursor batch already assessed an unpaid fine for this issue
        IF EXISTS (SELECT 1 FROM Fines WHERE issue_id = p_issue_id AND paid_status = 'Unpaid') THEN
            UPDATE Fines
            SET fine_amount   = p_fine_assessed,
                assessed_date = p_return_date
            WHERE issue_id = p_issue_id
              AND paid_status = 'Unpaid';
        ELSE
            INSERT INTO Fines (issue_id, member_id, fine_amount, fine_reason, paid_status, assessed_date)
            VALUES (p_issue_id, v_member_id, p_fine_assessed, 'Late Return', 'Unpaid', p_return_date);
        END IF;
    END IF;

    COMMIT;
    SET p_message = CONCAT('Book returned. Fine assessed: ', p_fine_assessed);
END$$

-- ----------------------------------------------------------------------------
-- 2.3 sp_pay_member_fines: Pays oldest full unpaid fines using INOUT parameter
-- ----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_pay_member_fines$$
CREATE PROCEDURE sp_pay_member_fines(
    IN    p_member_id         INT,
    IN    p_payment_date      DATE,
    INOUT p_payment_amount    DECIMAL(8,2),
    OUT   p_remaining_balance DECIMAL(8,2)
)
BEGIN
    DECLARE v_fine_id     INT;
    DECLARE v_fine_amount DECIMAL(8,2);
    DECLARE v_done        INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    WHILE v_done = 0 AND p_payment_amount > 0 DO
        SET v_fine_id = NULL;

        SELECT fine_id, fine_amount
        INTO v_fine_id, v_fine_amount
        FROM Fines
        WHERE member_id = p_member_id
          AND paid_status = 'Unpaid'
          AND fine_amount <= p_payment_amount
        ORDER BY assessed_date ASC, fine_id ASC
        LIMIT 1
        FOR UPDATE;

        IF v_fine_id IS NULL THEN
            SET v_done = 1;
        ELSE
            UPDATE Fines
            SET paid_status = 'Paid',
                paid_date   = p_payment_date
            WHERE fine_id = v_fine_id;

            SET p_payment_amount = ROUND(p_payment_amount - v_fine_amount, 2);
        END IF;
    END WHILE;

    SELECT COALESCE(SUM(fine_amount), 0.00)
    INTO p_remaining_balance
    FROM Fines
    WHERE member_id = p_member_id
      AND paid_status = 'Unpaid';

    COMMIT;
END$$

DELIMITER ;
