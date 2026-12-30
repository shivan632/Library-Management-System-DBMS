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
