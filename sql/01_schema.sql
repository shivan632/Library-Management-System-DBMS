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
