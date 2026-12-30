-- ============================================================================
-- Project Title : Library Management System
-- File          : 06_test_execution.sql
-- Purpose       : Functional verification of Views, Functions, Procedures,
--                 Cursors, and Triggers (Happy Path & Transactions)
-- Target DBMS   : MySQL 8.0
-- ============================================================================

USE JIIT;

-- 1. Inspect created tables & views
SHOW TABLES;
SELECT * FROM vw_active_borrowed_books ORDER BY issue_id;
SELECT * FROM vw_member_fine_summary ORDER BY member_id;

-- 2. Test Stored Functions directly
SELECT
    fn_calculate_overdue_fine('2026-12-01', '2026-12-12') AS overdue_11_days_fine,
    fn_calculate_overdue_fine('2026-12-15', '2026-12-12') AS on_time_fine,
    fn_member_active_borrow_count(1)                      AS member_1_active_borrows;

-- 3. TC01: Issue a book via sp_issue_book (Member 3 borrows Book 14, fulfilling/creating issue)
SELECT book_id, title, available_copies FROM Books WHERE book_id = 14;
CALL sp_issue_book(14, 3, '2026-12-12', 14, @new_issue_id, @issue_msg);
SELECT @new_issue_id AS new_issue_id, @issue_msg AS message;
SELECT book_id, title, available_copies FROM Books WHERE book_id = 14;

-- 4. TC02: Return an overdue book via sp_return_book (Issue 2 returned late on 2026-12-12)
SELECT book_id, title, available_copies FROM Books WHERE book_id = 1;
CALL sp_return_book(2, '2026-12-12', @fine_assessed, @return_msg);
SELECT @fine_assessed AS fine_assessed, @return_msg AS message;
SELECT book_id, title, available_copies FROM Books WHERE book_id = 1;

-- 5. TC03: Pay member fines using INOUT parameter procedure
SET @pay_amt = 200.00;
CALL sp_pay_member_fines(2, '2026-12-12', @pay_amt, @rem_bal);
SELECT @pay_amt AS unused_change, @rem_bal AS remaining_balance;
SELECT * FROM Fines WHERE member_id = 2;

-- 6. TC04: Run Cursor Procedure 1 — Batch Overdue Scanner as of 2026-12-20
CALL sp_process_overdue_books('2026-12-20', @overdue_cnt);
SELECT @overdue_cnt AS newly_marked_overdue;
SELECT issue_id, book_id, member_id, due_date, issue_status
FROM Book_Issues
WHERE issue_status = 'Overdue'
ORDER BY issue_id;

-- 7. TC05: Run Cursor Procedure 2 — Category Utilization Report
CALL sp_category_utilization_report();

-- 8. TC06: Inspect Audit Trail populated automatically by Triggers
SELECT log_id, table_name, action_type, record_id, member_id, details
FROM Library_Audit_Log
ORDER BY log_id;
