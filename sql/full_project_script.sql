-- ============================================================================
-- Project Title : Library Management System
-- File          : 01_schema.sql
-- Purpose       : Database creation, tables, constraints, and indexes (DDL)
-- Target DBMS   : MySQL 8.0
-- ============================================================================

DROP DATABASE IF EXISTS JIIT;
CREATE DATABASE JIIT
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE JIIT;

-- ----------------------------------------------------------------------------
-- 1. Members (EER Superclass for Student_Members and Faculty_Members)
-- ----------------------------------------------------------------------------
CREATE TABLE Members (
    member_id          INT AUTO_INCREMENT PRIMARY KEY,
    full_name          VARCHAR(100) NOT NULL,
    email              VARCHAR(120) NOT NULL UNIQUE,
    phone              VARCHAR(15)  NOT NULL,
    member_type        ENUM('Student', 'Faculty', 'Staff') NOT NULL,
    max_books_allowed  INT NOT NULL DEFAULT 3,
    join_date          DATE NOT NULL,
    membership_expiry  DATE NOT NULL,
    status             ENUM('Active', 'Suspended', 'Expired') NOT NULL DEFAULT 'Active',
    CONSTRAINT chk_member_quota CHECK (max_books_allowed BETWEEN 1 AND 10),
    CONSTRAINT chk_member_dates CHECK (membership_expiry >= join_date)
);

-- ----------------------------------------------------------------------------
-- 2. Student_Members (EER Specialization Subtype of Members)
-- ----------------------------------------------------------------------------
CREATE TABLE Student_Members (
    member_id      INT PRIMARY KEY,
    enrollment_no  VARCHAR(20) NOT NULL UNIQUE,
    program        VARCHAR(60) NOT NULL,
    semester       TINYINT NOT NULL,
    CONSTRAINT fk_student_member
        FOREIGN KEY (member_id) REFERENCES Members(member_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_semester CHECK (semester BETWEEN 1 AND 12)
);

-- ----------------------------------------------------------------------------
-- 3. Faculty_Members (EER Specialization Subtype of Members)
-- ----------------------------------------------------------------------------
CREATE TABLE Faculty_Members (
    member_id      INT PRIMARY KEY,
    employee_code  VARCHAR(20) NOT NULL UNIQUE,
    department     VARCHAR(80) NOT NULL,
    designation    VARCHAR(60) NOT NULL,
    CONSTRAINT fk_faculty_member
        FOREIGN KEY (member_id) REFERENCES Members(member_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- ----------------------------------------------------------------------------
-- 4. Categories
-- ----------------------------------------------------------------------------
CREATE TABLE Categories (
    category_id     INT AUTO_INCREMENT PRIMARY KEY,
    category_name   VARCHAR(80) NOT NULL UNIQUE,
    aisle_location  VARCHAR(30) NOT NULL,
    description     VARCHAR(255)
);

-- ----------------------------------------------------------------------------
-- 5. Publishers
-- ----------------------------------------------------------------------------
CREATE TABLE Publishers (
    publisher_id    INT AUTO_INCREMENT PRIMARY KEY,
    publisher_name  VARCHAR(120) NOT NULL UNIQUE,
    country         VARCHAR(60)  NOT NULL,
    contact_email   VARCHAR(120)
);

-- ----------------------------------------------------------------------------
-- 6. Authors
-- ----------------------------------------------------------------------------
CREATE TABLE Authors (
    author_id    INT AUTO_INCREMENT PRIMARY KEY,
    first_name   VARCHAR(60) NOT NULL,
    last_name    VARCHAR(60) NOT NULL,
    nationality  VARCHAR(60),
    birth_year   SMALLINT,
    CONSTRAINT chk_author_birth CHECK (birth_year IS NULL OR (birth_year BETWEEN 1000 AND 2020))
);

-- ----------------------------------------------------------------------------
-- 7. Books
-- ----------------------------------------------------------------------------
CREATE TABLE Books (
    book_id           INT AUTO_INCREMENT PRIMARY KEY,
    isbn              VARCHAR(20)  NOT NULL UNIQUE,
    title             VARCHAR(200) NOT NULL,
    category_id       INT NOT NULL,
    publisher_id      INT NOT NULL,
    publication_year  SMALLINT NOT NULL,
    edition           VARCHAR(30)  NOT NULL DEFAULT '1st Edition',
    total_copies      INT NOT NULL,
    available_copies  INT NOT NULL,
    unit_price        DECIMAL(8,2) NOT NULL,
    CONSTRAINT fk_book_category
        FOREIGN KEY (category_id) REFERENCES Categories(category_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_book_publisher
        FOREIGN KEY (publisher_id) REFERENCES Publishers(publisher_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_pub_year CHECK (publication_year BETWEEN 1800 AND 2030),
    CONSTRAINT chk_total_copies CHECK (total_copies >= 1),
    CONSTRAINT chk_avail_copies CHECK (available_copies >= 0 AND available_copies <= total_copies),
    CONSTRAINT chk_unit_price CHECK (unit_price > 0)
);

-- ----------------------------------------------------------------------------
-- 8. Book_Authors (M:N Associative Relation between Books and Authors)
-- ----------------------------------------------------------------------------
CREATE TABLE Book_Authors (
    book_id      INT NOT NULL,
    author_id    INT NOT NULL,
    author_role  ENUM('Primary', 'Co-Author', 'Editor') NOT NULL DEFAULT 'Primary',
    PRIMARY KEY (book_id, author_id),
    CONSTRAINT fk_ba_book
        FOREIGN KEY (book_id) REFERENCES Books(book_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_ba_author
        FOREIGN KEY (author_id) REFERENCES Authors(author_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ----------------------------------------------------------------------------
-- 9. Book_Issues
-- ----------------------------------------------------------------------------
CREATE TABLE Book_Issues (
    issue_id      INT AUTO_INCREMENT PRIMARY KEY,
    book_id       INT  NOT NULL,
    member_id     INT  NOT NULL,
    issue_date    DATE NOT NULL,
    due_date      DATE NOT NULL,
    return_date   DATE NULL,
    issue_status  ENUM('Issued', 'Returned', 'Overdue', 'Lost') NOT NULL DEFAULT 'Issued',
    CONSTRAINT fk_issue_book
        FOREIGN KEY (book_id) REFERENCES Books(book_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_issue_member
        FOREIGN KEY (member_id) REFERENCES Members(member_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_due_after_issue CHECK (due_date >= issue_date),
    CONSTRAINT chk_return_after_issue CHECK (return_date IS NULL OR return_date >= issue_date)
);

-- ----------------------------------------------------------------------------
-- 10. Reservations
-- ----------------------------------------------------------------------------
CREATE TABLE Reservations (
    reservation_id      INT AUTO_INCREMENT PRIMARY KEY,
    book_id             INT  NOT NULL,
    member_id           INT  NOT NULL,
    reservation_date    DATE NOT NULL,
    expiry_date         DATE NOT NULL,
    reservation_status  ENUM('Pending', 'Fulfilled', 'Cancelled', 'Expired') NOT NULL DEFAULT 'Pending',
    CONSTRAINT fk_res_book
        FOREIGN KEY (book_id) REFERENCES Books(book_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_res_member
        FOREIGN KEY (member_id) REFERENCES Members(member_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_res_dates CHECK (expiry_date >= reservation_date)
);

-- ----------------------------------------------------------------------------
-- 11. Fines
-- ----------------------------------------------------------------------------
CREATE TABLE Fines (
    fine_id        INT AUTO_INCREMENT PRIMARY KEY,
    issue_id       INT NOT NULL,
    member_id      INT NOT NULL,
    fine_amount    DECIMAL(8,2) NOT NULL,
    fine_reason    ENUM('Late Return', 'Damaged', 'Lost Book') NOT NULL DEFAULT 'Late Return',
    paid_status    ENUM('Unpaid', 'Paid', 'Waived') NOT NULL DEFAULT 'Unpaid',
    assessed_date  DATE NOT NULL,
    paid_date      DATE NULL,
    CONSTRAINT fk_fine_issue
        FOREIGN KEY (issue_id) REFERENCES Book_Issues(issue_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_fine_member
        FOREIGN KEY (member_id) REFERENCES Members(member_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_fine_amount CHECK (fine_amount >= 0),
    CONSTRAINT chk_fine_paid_date CHECK (paid_date IS NULL OR paid_date >= assessed_date)
);

-- ----------------------------------------------------------------------------
-- 12. Library_Audit_Log (Trigger-driven Audit Trail)
-- ----------------------------------------------------------------------------
CREATE TABLE Library_Audit_Log (
    log_id       INT AUTO_INCREMENT PRIMARY KEY,
    table_name   VARCHAR(50) NOT NULL,
    action_type  ENUM('INSERT', 'UPDATE', 'DELETE') NOT NULL,
    record_id    INT NOT NULL,
    member_id    INT NULL,
    details      VARCHAR(255) NOT NULL,
    changed_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Supporting Indexes for frequent search and join paths
CREATE INDEX idx_books_title ON Books(title);
CREATE INDEX idx_issues_member_status ON Book_Issues(member_id, issue_status);
CREATE INDEX idx_fines_member_status ON Fines(member_id, paid_status);


-- ============================================================================
-- Project Title : Library Management System
-- File          : 02_seed_data.sql
-- Purpose       : Populate realistic sample records across all tables (DML)
-- Target DBMS   : MySQL 8.0
-- ============================================================================

USE JIIT;

-- ----------------------------------------------------------------------------
-- 1. Categories
-- ----------------------------------------------------------------------------
INSERT INTO Categories (category_name, aisle_location, description) VALUES
('Computer Science',    'Aisle A1', 'Databases, algorithms, operating systems, and software engineering'),
('Data Science & AI',   'Aisle A2', 'Machine learning, artificial intelligence, and data engineering'),
('Mathematics',         'Aisle B1', 'Discrete mathematics, linear algebra, probability, and calculus'),
('Physics',             'Aisle B2', 'Theoretical physics, cosmology, and quantum mechanics'),
('Literature',          'Aisle C1', 'Classic fiction, dystopian novels, and world literature'),
('History',             'Aisle C2', 'World history, human civilization, and historical analysis');

-- ----------------------------------------------------------------------------
-- 2. Publishers
-- ----------------------------------------------------------------------------
INSERT INTO Publishers (publisher_name, country, contact_email) VALUES
('McGraw-Hill Education', 'USA',     'support@mheducation.com'),
('MIT Press',             'USA',     'info@mitpress.mit.edu'),
('Pearson Education',     'UK',      'academic@pearson.com'),
('O''Reilly Media',       'USA',     'orders@oreilly.com'),
('Springer',              'Germany', 'service@springer.com'),
('Penguin Classics',      'UK',      'contact@penguin.co.uk');

-- ----------------------------------------------------------------------------
-- 3. Authors
-- ----------------------------------------------------------------------------
INSERT INTO Authors (first_name, last_name, nationality, birth_year) VALUES
('Abraham',    'Silberschatz', 'American', 1948),
('Henry',      'Korth',        'American', 1953),
('S.',         'Sudarshan',    'Indian',   1965),
('Thomas',     'Cormen',       'American', 1956),
('Andrew',     'Tanenbaum',    'American', 1944),
('Stuart',     'Russell',      'British',  1962),
('Peter',      'Norvig',       'American', 1956),
('Donald',     'Knuth',        'American', 1938),
('Christopher','Bishop',       'British',  1959),
('Martin',     'Kleppmann',    'German',   1984),
('Kenneth',    'Rosen',        'American', 1950),
('Sheldon',    'Axler',        'American', 1949),
('Stephen',    'Hawking',      'British',  1942),
('George',     'Orwell',       'British',  1903),
('Yuval Noah', 'Harari',       'Israeli',  1976),
('Robert',     'Martin',       'American', 1952);

-- ----------------------------------------------------------------------------
-- 4. Members (Superclass) + Student_Members / Faculty_Members (Subtypes)
-- ----------------------------------------------------------------------------
INSERT INTO Members (full_name, email, phone, member_type, max_books_allowed, join_date, membership_expiry, status) VALUES
('Aarav Sharma',    'aarav.sharma@jiit.ac.in',   '9811011001', 'Student', 3, '2025-08-01', '2027-07-31', 'Active'),
('Ananya Verma',    'ananya.verma@jiit.ac.in',   '9811011002', 'Student', 3, '2025-08-01', '2027-07-31', 'Active'),
('Rohan Gupta',     'rohan.gupta@jiit.ac.in',    '9811011003', 'Student', 3, '2025-08-05', '2027-07-31', 'Active'),
('Priya Nair',      'priya.nair@jiit.ac.in',     '9811011004', 'Student', 3, '2025-08-10', '2027-07-31', 'Active'),
('Kabir Mehta',     'kabir.mehta@jiit.ac.in',    '9811011005', 'Student', 3, '2025-08-12', '2027-07-31', 'Active'),
('Sneha Kulkarni',  'sneha.kulkarni@jiit.ac.in', '9811011006', 'Student', 3, '2025-08-15', '2027-07-31', 'Active'),
('Dr. Vikram Rao',  'vikram.rao@jiit.ac.in',     '9811022001', 'Faculty', 6, '2022-07-01', '2028-06-30', 'Active'),
('Dr. Meera Joshi', 'meera.joshi@jiit.ac.in',    '9811022002', 'Faculty', 6, '2023-01-15', '2028-06-30', 'Active'),
('Prof. Rajeev Sen','rajeev.sen@jiit.ac.in',     '9811022003', 'Faculty', 6, '2021-07-01', '2028-06-30', 'Active'),
('Manoj Tiwari',    'manoj.tiwari@jiit.ac.in',   '9811033001', 'Staff',   2, '2024-01-10', '2026-06-30', 'Suspended');

INSERT INTO Student_Members (member_id, enrollment_no, program, semester) VALUES
(1, '24103001', 'B.Tech CSE',  3),
(2, '24103002', 'B.Tech CSE',  3),
(3, '24103003', 'B.Tech IT',   3),
(4, '24103004', 'B.Tech AIML', 3),
(5, '24103005', 'B.Tech CS',   3),
(6, '24103006', 'B.Tech CSE',  5);

INSERT INTO Faculty_Members (member_id, employee_code, department, designation) VALUES
(7, 'FAC101', 'Computer Science & Engineering', 'Associate Professor'),
(8, 'FAC102', 'Artificial Intelligence & ML',   'Assistant Professor'),
(9, 'FAC103', 'Mathematics & Humanities',       'Professor');

-- ----------------------------------------------------------------------------
-- 5. Books
-- ----------------------------------------------------------------------------
INSERT INTO Books (isbn, title, category_id, publisher_id, publication_year, edition, total_copies, available_copies, unit_price) VALUES
('978-0078022159', 'Database System Concepts',                  1, 1, 2019, '7th Edition', 5, 3, 850.00),
('978-0262046305', 'Introduction to Algorithms',                1, 2, 2022, '4th Edition', 4, 3, 1250.00),
('978-1119800361', 'Operating System Concepts',                 1, 1, 2021, '10th Edition',3, 2, 790.00),
('978-0132126953', 'Computer Networks',                         1, 3, 2021, '6th Edition', 2, 0, 720.00),
('978-0134610993', 'Artificial Intelligence: A Modern Approach',2, 3, 2020, '4th Edition', 3, 2, 1100.00),
('978-0201896831', 'The Art of Computer Programming Vol. 1',    1, 3, 1997, '3rd Edition', 2, 2, 1600.00),
('978-0387310732', 'Pattern Recognition and Machine Learning',  2, 5, 2006, '1st Edition', 3, 2, 980.00),
('978-1449373320', 'Designing Data-Intensive Applications',     2, 4, 2017, '1st Edition', 4, 3, 950.00),
('978-1259676512', 'Discrete Mathematics and Its Applications', 3, 1, 2018, '8th Edition', 5, 5, 680.00),
('978-3031410253', 'Linear Algebra Done Right',                 3, 5, 2024, '4th Edition', 3, 3, 620.00),
('978-0553380163', 'A Brief History of Time',                   4, 6, 1998, '10th Anniv.', 3, 2, 450.00),
('978-0141036144', '1984',                                      5, 6, 2008, 'Reprint',     4, 4, 350.00),
('978-0099590088', 'Sapiens: A Brief History of Humankind',     6, 6, 2015, '1st Edition', 3, 2, 520.00),
('978-0132350884', 'Clean Code',                                1, 3, 2008, '1st Edition', 3, 3, 760.00),
('978-1492082798', 'Learning SQL',                              1, 4, 2020, '3rd Edition', 2, 2, 640.00);

-- ----------------------------------------------------------------------------
-- 6. Book_Authors (M:N Mapping)
-- ----------------------------------------------------------------------------
INSERT INTO Book_Authors (book_id, author_id, author_role) VALUES
(1,  1, 'Primary'),
(1,  2, 'Co-Author'),
(1,  3, 'Co-Author'),
(2,  4, 'Primary'),
(3,  1, 'Primary'),
(4,  5, 'Primary'),
(5,  6, 'Primary'),
(5,  7, 'Co-Author'),
(6,  8, 'Primary'),
(7,  9, 'Primary'),
(8, 10, 'Primary'),
(9, 11, 'Primary'),
(10,12, 'Primary'),
(11,13, 'Primary'),
(12,14, 'Primary'),
(13,15, 'Primary'),
(14,16, 'Primary'),
(15,10, 'Editor');

-- ----------------------------------------------------------------------------
-- 7. Book_Issues (Active count per book matches Books.available_copies)
-- ----------------------------------------------------------------------------
INSERT INTO Book_Issues (book_id, member_id, issue_date, due_date, return_date, issue_status) VALUES
(1,  1, '2026-12-01', '2026-12-15', NULL,         'Issued'),
(1,  2, '2026-11-10', '2026-11-24', NULL,         'Overdue'),
(2,  3, '2026-12-03', '2026-12-17', NULL,         'Issued'),
(3,  4, '2026-11-15', '2026-11-29', NULL,         'Overdue'),
(4,  1, '2026-12-02', '2026-12-16', NULL,         'Issued'),
(4,  7, '2026-11-20', '2026-12-20', NULL,         'Issued'),
(5,  5, '2026-12-05', '2026-12-19', NULL,         'Issued'),
(6,  7, '2026-10-01', '2026-10-31', '2026-10-25', 'Returned'),
(7,  8, '2026-11-28', '2026-12-28', NULL,         'Issued'),
(8,  2, '2026-12-04', '2026-12-18', NULL,         'Issued'),
(9,  3, '2026-10-10', '2026-10-24', '2026-10-28', 'Returned'),
(11, 6, '2026-11-12', '2026-11-26', NULL,         'Overdue'),
(12, 5, '2026-09-15', '2026-09-29', '2026-09-27', 'Returned'),
(13, 9, '2026-11-25', '2026-12-25', NULL,         'Issued');

-- ----------------------------------------------------------------------------
-- 8. Reservations
-- ----------------------------------------------------------------------------
INSERT INTO Reservations (book_id, member_id, reservation_date, expiry_date, reservation_status) VALUES
(4, 3, '2026-12-06', '2026-12-16', 'Pending'),
(4, 5, '2026-12-08', '2026-12-18', 'Pending'),
(1, 4, '2026-11-20', '2026-11-30', 'Expired'),
(2, 1, '2026-11-01', '2026-11-10', 'Fulfilled');

-- ----------------------------------------------------------------------------
-- 9. Fines
-- ----------------------------------------------------------------------------
INSERT INTO Fines (issue_id, member_id, fine_amount, fine_reason, paid_status, assessed_date, paid_date) VALUES
(11, 3,  40.00, 'Late Return', 'Paid',   '2026-10-28', '2026-10-29'),
(2,  2, 180.00, 'Late Return', 'Unpaid', '2026-12-12', NULL),
(4,  4, 130.00, 'Late Return', 'Unpaid', '2026-12-12', NULL),
(12, 6, 160.00, 'Late Return', 'Unpaid', '2026-12-12', NULL);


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

-- 6. TC04: Run Cursor Procedure 1 â€” Batch Overdue Scanner as of 2026-12-20
CALL sp_process_overdue_books('2026-12-20', @overdue_cnt);
SELECT @overdue_cnt AS newly_marked_overdue;
SELECT issue_id, book_id, member_id, due_date, issue_status
FROM Book_Issues
WHERE issue_status = 'Overdue'
ORDER BY issue_id;

-- 7. TC05: Run Cursor Procedure 2 â€” Category Utilization Report
CALL sp_category_utilization_report();

-- 8. TC06: Inspect Audit Trail populated automatically by Triggers
SELECT log_id, table_name, action_type, record_id, member_id, details
FROM Library_Audit_Log
ORDER BY log_id;

