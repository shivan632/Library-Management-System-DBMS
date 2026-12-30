-- ============================================================================
-- Project Title : Library Management System
-- File          : 07_edge_cases.sql
-- Purpose       : Edge cases & constraint validation (run with mysql --force)
-- Target DBMS   : MySQL 8.0
-- ============================================================================

USE JIIT;

-- EC01: Duplicate UNIQUE key violation (duplicate ISBN)
INSERT INTO Books (isbn, title, category_id, publisher_id, publication_year, edition, total_copies, available_copies, unit_price)
VALUES ('978-0078022159', 'Duplicate ISBN Test', 1, 1, 2024, '1st', 2, 2, 500.00);

-- EC02: NOT NULL violation (NULL book title)
INSERT INTO Books (isbn, title, category_id, publisher_id, publication_year, edition, total_copies, available_copies, unit_price)
VALUES ('978-9999999999', NULL, 1, 1, 2024, '1st', 2, 2, 500.00);

-- EC03: FOREIGN KEY violation (non-existent category_id = 999)
INSERT INTO Books (isbn, title, category_id, publisher_id, publication_year, edition, total_copies, available_copies, unit_price)
VALUES ('978-8888888888', 'Invalid Category Book', 999, 1, 2024, '1st', 2, 2, 500.00);

-- EC04: CHECK constraint violation (available_copies > total_copies)
INSERT INTO Books (isbn, title, category_id, publisher_id, publication_year, edition, total_copies, available_copies, unit_price)
VALUES ('978-7777777777', 'Invalid Stock Book', 1, 1, 2024, '1st', 2, 5, 500.00);

-- EC05: Trigger rejection — Out of stock (Book 4 has available_copies = 0)
INSERT INTO Book_Issues (book_id, member_id, issue_date, due_date, issue_status)
VALUES (4, 3, '2026-12-12', '2026-12-26', 'Issued');

-- EC06: Trigger rejection — Suspended member (Member 10 is Suspended)
INSERT INTO Book_Issues (book_id, member_id, issue_date, due_date, issue_status)
VALUES (14, 10, '2026-12-12', '2026-12-26', 'Issued');

-- EC07: Stored Procedure graceful validation — Member 10 Suspended & Book 4 Out of Stock
CALL sp_issue_book(14, 10, '2026-12-12', 14, @ec_id1, @ec_msg1);
SELECT @ec_id1 AS issue_id_suspended, @ec_msg1 AS suspended_member_msg;

CALL sp_issue_book(4, 5, '2026-12-12', 14, @ec_id2, @ec_msg2);
SELECT @ec_id2 AS issue_id_nostock, @ec_msg2 AS no_stock_msg;

-- EC08: Referential integrity RESTRICT violation — Delete a category referenced by Books
DELETE FROM Categories WHERE category_id = 1;
