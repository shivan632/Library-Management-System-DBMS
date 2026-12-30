-- ============================================================================
-- Project Title : Library Management System
-- File          : 05_cursors_triggers.sql
-- Purpose       : Cursor-based Procedures and BEFORE / AFTER Triggers
-- Target DBMS   : MySQL 8.0
-- ============================================================================

USE JIIT;

DELIMITER $$

-- ============================================================================
-- SECTION 1: CURSOR-BASED STORED PROCEDURES
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1.1 sp_process_overdue_books: Cursor scans active issues past due_date,
--     marks them Overdue, and assesses/updates Late Return fines
-- ----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_process_overdue_books$$
CREATE PROCEDURE sp_process_overdue_books(
    IN  p_as_of_date    DATE,
    OUT p_overdue_count INT
)
BEGIN
    DECLARE v_done       INT DEFAULT 0;
    DECLARE v_issue_id   INT;
    DECLARE v_member_id  INT;
    DECLARE v_due_date   DATE;
    DECLARE v_fine_amt   DECIMAL(8,2);

    DECLARE cur_overdue CURSOR FOR
        SELECT issue_id, member_id, due_date
        FROM Book_Issues
        WHERE issue_status = 'Issued'
          AND due_date < p_as_of_date;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    SET p_overdue_count = 0;

    OPEN cur_overdue;

    read_loop: LOOP
        FETCH cur_overdue INTO v_issue_id, v_member_id, v_due_date;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        UPDATE Book_Issues
        SET issue_status = 'Overdue'
        WHERE issue_id = v_issue_id;

        SET v_fine_amt = fn_calculate_overdue_fine(v_due_date, p_as_of_date);

        IF v_fine_amt > 0.00 THEN
            IF EXISTS (SELECT 1 FROM Fines WHERE issue_id = v_issue_id AND paid_status = 'Unpaid') THEN
                UPDATE Fines
                SET fine_amount   = v_fine_amt,
                    assessed_date = p_as_of_date
                WHERE issue_id = v_issue_id
                  AND paid_status = 'Unpaid';
            ELSE
                INSERT INTO Fines (issue_id, member_id, fine_amount, fine_reason, paid_status, assessed_date)
                VALUES (v_issue_id, v_member_id, v_fine_amt, 'Late Return', 'Unpaid', p_as_of_date);
            END IF;
        END IF;

        SET p_overdue_count = p_overdue_count + 1;
    END LOOP;

    CLOSE cur_overdue;
END$$

-- ----------------------------------------------------------------------------
-- 1.2 sp_category_utilization_report: Cursor computes per-category inventory
--     and circulation utilization % into a summary report
-- ----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_category_utilization_report$$
CREATE PROCEDURE sp_category_utilization_report()
BEGIN
    DECLARE v_done         INT DEFAULT 0;
    DECLARE v_cat_id       INT;
    DECLARE v_cat_name     VARCHAR(80);
    DECLARE v_titles       INT;
    DECLARE v_total        INT;
    DECLARE v_avail        INT;
    DECLARE v_loaned       INT;
    DECLARE v_util_pct     DECIMAL(5,2);

    DECLARE cur_categories CURSOR FOR
        SELECT category_id, category_name
        FROM Categories
        ORDER BY category_id;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DROP TEMPORARY TABLE IF EXISTS tmp_category_utilization;
    CREATE TEMPORARY TABLE tmp_category_utilization (
        category_id      INT,
        category_name    VARCHAR(80),
        total_titles     INT,
        total_copies     INT,
        loaned_copies    INT,
        available_copies INT,
        utilization_pct  DECIMAL(5,2)
    );

    OPEN cur_categories;

    cat_loop: LOOP
        FETCH cur_categories INTO v_cat_id, v_cat_name;
        IF v_done = 1 THEN
            LEAVE cat_loop;
        END IF;

        SELECT
            COUNT(*),
            COALESCE(SUM(total_copies), 0),
            COALESCE(SUM(available_copies), 0)
        INTO v_titles, v_total, v_avail
        FROM Books
        WHERE category_id = v_cat_id;

        SET v_loaned = v_total - v_avail;
        IF v_total > 0 THEN
            SET v_util_pct = ROUND((v_loaned / v_total) * 100, 2);
        ELSE
            SET v_util_pct = 0.00;
        END IF;

        INSERT INTO tmp_category_utilization
        VALUES (v_cat_id, v_cat_name, v_titles, v_total, v_loaned, v_avail, v_util_pct);
    END LOOP;

    CLOSE cur_categories;

    SELECT * FROM tmp_category_utilization ORDER BY utilization_pct DESC, category_name;
    DROP TEMPORARY TABLE IF EXISTS tmp_category_utilization;
END$$

-- ============================================================================
-- SECTION 2: TRIGGERS (VALIDATION, INVENTORY SYNC, AUDIT LOGGING)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 2.1 BEFORE INSERT on Book_Issues: Enforce member status, quota & stock
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_before_book_issue_insert$$
CREATE TRIGGER trg_before_book_issue_insert
BEFORE INSERT ON Book_Issues
FOR EACH ROW
BEGIN
    DECLARE v_avail         INT;
    DECLARE v_member_status VARCHAR(20);
    DECLARE v_max_allowed   INT;
    DECLARE v_active_count  INT;

    SELECT available_copies
    INTO v_avail
    FROM Books
    WHERE book_id = NEW.book_id;

    IF v_avail IS NULL OR v_avail <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Trigger Error: Cannot issue book because available_copies is 0.';
    END IF;

    SELECT status, max_books_allowed
    INTO v_member_status, v_max_allowed
    FROM Members
    WHERE member_id = NEW.member_id;

    IF v_member_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Trigger Error: Cannot issue book to a Suspended or Expired member.';
    END IF;

    SELECT COUNT(*)
    INTO v_active_count
    FROM Book_Issues
    WHERE member_id = NEW.member_id
      AND issue_status IN ('Issued', 'Overdue');

    IF NEW.issue_status IN ('Issued', 'Overdue') AND v_active_count >= v_max_allowed THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Trigger Error: Member has reached maximum allowed active books.';
    END IF;
END$$

-- ----------------------------------------------------------------------------
-- 2.2 AFTER INSERT on Book_Issues: Decrement available_copies & log audit
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_after_book_issue_insert$$
CREATE TRIGGER trg_after_book_issue_insert
AFTER INSERT ON Book_Issues
FOR EACH ROW
BEGIN
    IF NEW.issue_status IN ('Issued', 'Overdue') THEN
        UPDATE Books
        SET available_copies = available_copies - 1
        WHERE book_id = NEW.book_id;
    END IF;

    INSERT INTO Library_Audit_Log (table_name, action_type, record_id, member_id, details)
    VALUES (
        'Book_Issues',
        'INSERT',
        NEW.issue_id,
        NEW.member_id,
        CONCAT('Issued book_id=', NEW.book_id, ', status=', NEW.issue_status, ', due=', NEW.due_date)
    );
END$$

-- ----------------------------------------------------------------------------
-- 2.3 AFTER UPDATE on Book_Issues: Restore stock on return & log audit
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_after_book_issue_update$$
CREATE TRIGGER trg_after_book_issue_update
AFTER UPDATE ON Book_Issues
FOR EACH ROW
BEGIN
    IF OLD.issue_status IN ('Issued', 'Overdue') AND NEW.issue_status = 'Returned' THEN
        UPDATE Books
        SET available_copies = available_copies + 1
        WHERE book_id = NEW.book_id;
    END IF;

    IF OLD.issue_status <> NEW.issue_status THEN
        INSERT INTO Library_Audit_Log (table_name, action_type, record_id, member_id, details)
        VALUES (
            'Book_Issues',
            'UPDATE',
            NEW.issue_id,
            NEW.member_id,
            CONCAT('Status changed from ', OLD.issue_status, ' to ', NEW.issue_status, ' for book_id=', NEW.book_id)
        );
    END IF;
END$$

-- ----------------------------------------------------------------------------
-- 2.4 AFTER INSERT & AFTER UPDATE on Fines: Audit fine assessments & payments
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_after_fine_insert$$
CREATE TRIGGER trg_after_fine_insert
AFTER INSERT ON Fines
FOR EACH ROW
BEGIN
    INSERT INTO Library_Audit_Log (table_name, action_type, record_id, member_id, details)
    VALUES (
        'Fines',
        'INSERT',
        NEW.fine_id,
        NEW.member_id,
        CONCAT('Fine assessed: amount=', NEW.fine_amount, ', reason=', NEW.fine_reason, ', status=', NEW.paid_status)
    );
END$$

DROP TRIGGER IF EXISTS trg_after_fine_update$$
CREATE TRIGGER trg_after_fine_update
AFTER UPDATE ON Fines
FOR EACH ROW
BEGIN
    INSERT INTO Library_Audit_Log (table_name, action_type, record_id, member_id, details)
    VALUES (
        'Fines',
        'UPDATE',
        NEW.fine_id,
        NEW.member_id,
        CONCAT('Fine updated: amount=', NEW.fine_amount, ', status=', OLD.paid_status, '->', NEW.paid_status)
    );
END$$

DELIMITER ;
