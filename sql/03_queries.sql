-- ============================================================================
-- Project Title : Library Management System
-- File          : 03_queries.sql
-- Purpose       : DDL alterations, Views, DML, Joins, Subqueries, Aggregates
-- Target DBMS   : MySQL 8.0
-- ============================================================================

USE JIIT;

-- ============================================================================
-- SECTION 1: DDL OPERATIONS (ALTER TABLE, INDEX, VIEWS)
-- ============================================================================

-- 1.1 Add a shelf_code column to Books
ALTER TABLE Books
    ADD COLUMN shelf_code VARCHAR(20) NULL AFTER edition;

UPDATE Books
SET shelf_code = CONCAT('SH-', LPAD(category_id, 2, '0'), '-', LPAD(book_id, 3, '0'));

-- 1.2 Create an index on publication_year for year-based catalog filters
CREATE INDEX idx_books_pub_year ON Books(publication_year);

-- 1.3 View: Active and Overdue Borrowed Books
CREATE OR REPLACE VIEW vw_active_borrowed_books AS
SELECT
    bi.issue_id,
    m.member_id,
    m.full_name AS member_name,
    m.member_type,
    b.book_id,
    b.isbn,
    b.title AS book_title,
    bi.issue_date,
    bi.due_date,
    bi.issue_status
FROM Book_Issues bi
JOIN Members m ON bi.member_id = m.member_id
JOIN Books b   ON bi.book_id = b.book_id
WHERE bi.issue_status IN ('Issued', 'Overdue');

-- 1.4 View: Member Fine Summary
CREATE OR REPLACE VIEW vw_member_fine_summary AS
SELECT
    m.member_id,
    m.full_name,
    m.member_type,
    COUNT(f.fine_id) AS total_fine_records,
    COALESCE(SUM(CASE WHEN f.paid_status = 'Unpaid' THEN f.fine_amount ELSE 0 END), 0.00) AS unpaid_fines,
    COALESCE(SUM(CASE WHEN f.paid_status = 'Paid'   THEN f.fine_amount ELSE 0 END), 0.00) AS paid_fines
FROM Members m
LEFT JOIN Fines f ON m.member_id = f.member_id
GROUP BY m.member_id, m.full_name, m.member_type;

-- ============================================================================
-- SECTION 2: DML OPERATIONS (INSERT, UPDATE, DELETE)
-- ============================================================================

-- 2.1 INSERT: Add a new book and link its author
INSERT INTO Books (isbn, title, category_id, publisher_id, publication_year, edition, shelf_code, total_copies, available_copies, unit_price)
VALUES ('978-0133591620', 'Modern Operating Systems', 1, 3, 2014, '4th Edition', 'SH-01-016', 3, 3, 880.00);

INSERT INTO Book_Authors (book_id, author_id, author_role)
SELECT book_id, 5, 'Primary'
FROM Books
WHERE isbn = '978-0133591620';

-- 2.2 UPDATE: Apply a 5% replacement-cost adjustment on Mathematics books
UPDATE Books
SET unit_price = ROUND(unit_price * 1.05, 2)
WHERE category_id = (SELECT category_id FROM Categories WHERE category_name = 'Mathematics');

-- 2.3 DELETE: Purge expired reservations older than 2026-12-01
DELETE FROM Reservations
WHERE reservation_status = 'Expired'
  AND expiry_date < '2026-12-01';

-- ============================================================================
-- SECTION 3: JOINS (INNER, LEFT, RIGHT, MULTI-TABLE, SELF-JOIN)
-- ============================================================================

-- 3.1 INNER JOIN: Books with Category and Publisher details
SELECT
    b.book_id,
    b.title,
    c.category_name,
    c.aisle_location,
    p.publisher_name,
    b.available_copies,
    b.total_copies
FROM Books b
INNER JOIN Categories c ON b.category_id = c.category_id
INNER JOIN Publishers p ON b.publisher_id = p.publisher_id
ORDER BY c.category_name, b.title;

-- 3.2 LEFT JOIN: All books and their active/overdue issues (includes unborrowed books)
SELECT
    b.book_id,
    b.title,
    b.available_copies,
    bi.issue_id,
    bi.issue_status,
    bi.due_date
FROM Books b
LEFT JOIN Book_Issues bi
       ON b.book_id = bi.book_id
      AND bi.issue_status IN ('Issued', 'Overdue')
ORDER BY b.book_id;

-- 3.3 RIGHT JOIN: All members and any fines assessed (includes fine-free members)
SELECT
    m.member_id,
    m.full_name,
    m.member_type,
    f.fine_id,
    f.fine_amount,
    f.paid_status
FROM Fines f
RIGHT JOIN Members m ON f.member_id = m.member_id
ORDER BY m.member_id;

-- 3.4 MULTI-TABLE JOIN: Active loans with Member, Book, and Authors
SELECT
    bi.issue_id,
    m.full_name AS borrower,
    m.member_type,
    b.title AS book_title,
    GROUP_CONCAT(CONCAT(a.first_name, ' ', a.last_name) ORDER BY ba.author_role SEPARATOR ', ') AS authors,
    bi.issue_date,
    bi.due_date,
    bi.issue_status
FROM Book_Issues bi
JOIN Members m       ON bi.member_id = m.member_id
JOIN Books b         ON bi.book_id = b.book_id
JOIN Book_Authors ba ON b.book_id = ba.book_id
JOIN Authors a       ON ba.author_id = a.author_id
WHERE bi.issue_status IN ('Issued', 'Overdue')
GROUP BY bi.issue_id, m.full_name, m.member_type, b.title, bi.issue_date, bi.due_date, bi.issue_status
ORDER BY bi.due_date;

-- 3.5 SELF-JOIN: Pairs of books in the same category published within 3 years of each other
SELECT
    b1.title AS book_1,
    b1.publication_year AS year_1,
    b2.title AS book_2,
    b2.publication_year AS year_2,
    c.category_name
FROM Books b1
JOIN Books b2 ON b1.category_id = b2.category_id AND b1.book_id < b2.book_id
JOIN Categories c ON b1.category_id = c.category_id
WHERE ABS(b1.publication_year - b2.publication_year) <= 3
ORDER BY c.category_name, b1.title;

-- ============================================================================
-- SECTION 4: SUBQUERIES (SCALAR, MULTI-ROW, EXISTS, CORRELATED)
-- ============================================================================

-- 4.1 Scalar Subquery: Books priced above the overall average book price
SELECT
    book_id,
    title,
    unit_price
FROM Books
WHERE unit_price > (SELECT AVG(unit_price) FROM Books)
ORDER BY unit_price DESC;

-- 4.2 Multi-row Subquery (NOT IN): Books that have never been issued
SELECT
    book_id,
    isbn,
    title,
    total_copies
FROM Books
WHERE book_id NOT IN (SELECT DISTINCT book_id FROM Book_Issues)
ORDER BY book_id;

-- 4.3 EXISTS Subquery: Members who currently have at least one unpaid fine
SELECT
    m.member_id,
    m.full_name,
    m.email,
    m.member_type
FROM Members m
WHERE EXISTS (
    SELECT 1
    FROM Fines f
    WHERE f.member_id = m.member_id
      AND f.paid_status = 'Unpaid'
);

-- 4.4 Correlated Subquery: Books whose available copies are below their category average
SELECT
    b.book_id,
    b.title,
    c.category_name,
    b.available_copies
FROM Books b
JOIN Categories c ON b.category_id = c.category_id
WHERE b.available_copies < (
    SELECT AVG(b2.available_copies)
    FROM Books b2
    WHERE b2.category_id = b.category_id
);

-- ============================================================================
-- SECTION 5: AGGREGATE FUNCTIONS (COUNT, SUM, AVG, MIN, MAX, GROUP BY, HAVING)
-- ============================================================================

-- 5.1 Category-wise inventory and pricing statistics
SELECT
    c.category_name,
    COUNT(b.book_id)        AS distinct_titles,
    SUM(b.total_copies)     AS total_stock,
    SUM(b.available_copies) AS available_stock,
    ROUND(AVG(b.unit_price), 2) AS avg_price,
    MIN(b.unit_price)       AS min_price,
    MAX(b.unit_price)       AS max_price
FROM Categories c
LEFT JOIN Books b ON c.category_id = b.category_id
GROUP BY c.category_id, c.category_name
ORDER BY total_stock DESC;

-- 5.2 Members with total unpaid fines exceeding 100.00 (GROUP BY + HAVING)
SELECT
    m.member_id,
    m.full_name,
    COUNT(f.fine_id)   AS unpaid_fine_count,
    SUM(f.fine_amount) AS total_unpaid_amount
FROM Members m
JOIN Fines f ON m.member_id = f.member_id
WHERE f.paid_status = 'Unpaid'
GROUP BY m.member_id, m.full_name
HAVING SUM(f.fine_amount) > 100.00
ORDER BY total_unpaid_amount DESC;

-- 5.3 Most frequently borrowed books
SELECT
    b.book_id,
    b.title,
    COUNT(bi.issue_id) AS times_borrowed
FROM Books b
JOIN Book_Issues bi ON b.book_id = bi.book_id
GROUP BY b.book_id, b.title
HAVING COUNT(bi.issue_id) >= 1
ORDER BY times_borrowed DESC, b.title;
