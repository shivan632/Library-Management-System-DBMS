<div align="center">

# 📚 Library Management System — DBMS Lab Project

**A normalized, trigger-automated, transactional MySQL 8.0 database application**  
*Designed & implemented for the Database Management System Lab (`DBMS LAB`) at Jaypee Institute of Information Technology (JIIT), Noida*

[![DBMS](https://img.shields.io/badge/MySQL-8.0.42-4479A1?style=for-the-badge&logo=mysql&logoColor=white)](https://www.mysql.com/)
[![Schema](https://img.shields.io/badge/Normalization-3NF%20%2F%20BCNF-0F766E?style=for-the-badge)](#database-architecture--design)
[![Tables](https://img.shields.io/badge/Tables-12%20InnoDB-1E40AF?style=for-the-badge)](#schema-overview-12-tables--2-views--4-indexes)
[![Automation](https://img.shields.io/badge/Procedures%20%7C%20Triggers%20%7C%20Cursors-Verified-15803D?style=for-the-badge)](#procedural-sql--automation)
[![Report](https://img.shields.io/badge/Project%20Report-DOCX-2B579A?style=for-the-badge&logo=microsoftword&logoColor=white)](Library_Management_System_Report_v2.docx)

[Overview](#-overview) • [Database Design](#-database-architecture--design) • [SQL Features](#-sql-queries--procedural-automation) • [Quick Start](#-quick-start) • [Screenshots](#-execution-screenshots) • [Repository Structure](#-repository-structure)

</div>

---

## 🎯 Overview

The **Library Management System** (database `JIIT`) replaces error-prone manual registers and flat spreadsheets with an **ACID-compliant MySQL 8.0** relational database. It tracks multi-copy book inventories, enforces role-specific borrowing limits, manages reservations, computes overdue fines (`10.00/day`), runs cursor-based batch sweeps, and maintains an immutable trigger-driven audit log.

### ✨ Key Highlights
- **EER Modeling with Disjoint Specialization:** `Members` superclass specialized into `Student_Members` (3-book quota) and `Faculty_Members` (6-book quota), plus `Staff` accounts.
- **Zero-Redundancy BCNF Schema:** 12 normalized tables with `PRIMARY KEY`, `FOREIGN KEY` (`ON DELETE RESTRICT` / `CASCADE`), `UNIQUE`, `NOT NULL`, `DEFAULT`, and `CHECK` constraints.
- **Defense-in-Depth Validation:** Rules enforced both declaratively (`CHECK`, `FK`) and procedurally (`BEFORE INSERT` triggers raising `SIGNAL SQLSTATE '45000'`).
- **Transactional Circulation Workflows:** `START TRANSACTION`, `FOR UPDATE` row-level locks, `COMMIT`, and `EXIT HANDLER FOR SQLEXCEPTION` (`GET DIAGNOSTICS` + `ROLLBACK`).
- **Automated Inventory & Audit Trail:** `AFTER INSERT` / `AFTER UPDATE` triggers automatically adjust `Books.available_copies` and log every issue, return, and fine event in `Library_Audit_Log`.

---

## 🏛️ Database Architecture & Design

### 1. Enhanced Entity–Relationship (EER) Diagram
> Models strong entities, `1:N` catalog/circulation relationships, the `M:N` authorship bridge (`Book_Authors`), and **partial disjoint specialization `(d)`** on `Members`.

![Enhanced Entity-Relationship Diagram](docs/eer_diagram.png)

### 2. Final Relational Schema (`JIIT` — 3NF / BCNF)
> Full PK–FK referential mapping across all 12 tables. See [docs/relational_schema.md](docs/relational_schema.md) for functional dependencies, anomaly analysis, and 1NF → BCNF normalization proofs, and [docs/er_diagram.mmd](docs/er_diagram.mmd) for the Mermaid source.

![Final Relational Database Schema](docs/final_schema_diagram.png)

### Schema Overview (12 Tables • 2 Views • 4 Indexes)

| Category | Object Name | Purpose & Key Constraints |
| :--- | :--- | :--- |
| **Members (EER)** | `Members` | Superclass (`member_id` PK, `email` UK, `member_type`, `max_books_allowed`, `status`) |
| | `Student_Members` | Disjoint subtype (`member_id` PK/FK `CASCADE`, `enrollment_no` UK, `program`, `semester`) |
| | `Faculty_Members` | Disjoint subtype (`member_id` PK/FK `CASCADE`, `employee_code` UK, `department`, `designation`) |
| **Catalog** | `Categories` | Subject classification (`category_id` PK, `category_name` UK, `aisle_location`) |
| | `Publishers` | Publisher directory (`publisher_id` PK, `publisher_name` UK, `country`) |
| | `Authors` | Author registry (`author_id` PK, `first_name`, `last_name`, `birth_year` `CHECK`) |
| | `Books` | Catalog & stock (`book_id` PK, `isbn` UK, `shelf_code`, `chk_avail_copies`, `chk_unit_price`) |
| | `Book_Authors` | Resolves `M:N` Books–Authors (`(book_id, author_id)` PK, `author_role`) |
| **Circulation** | `Book_Issues` | Loan lifecycle (`issue_id` PK, `issue_status`, `chk_due_after_issue`, `chk_return_after_issue`) |
| | `Reservations` | Book hold queue (`reservation_id` PK, `reservation_status`, `chk_res_dates`) |
| | `Fines` | Late/damage/loss penalties (`fine_id` PK, `fine_amount >= 0`, `paid_status`) |
| **Auditing** | `Library_Audit_Log` | Trigger-populated event log (`log_id` PK, `table_name`, `action_type`, `details`, `changed_at`) |
| **Views** | `vw_active_borrowed_books` | Live view of all `Issued` and `Overdue` loans with borrower & ISBN details |
| | `vw_member_fine_summary` | Per-member aggregated counts and totals of `Unpaid` and `Paid` fines |
| **Indexes** | `idx_books_title`, `idx_books_pub_year`, `idx_issues_member_status`, `idx_fines_member_status` | Secondary B-tree indexes for fast title, year, loan, and fine lookups |

---

## ⚙️ SQL Queries & Procedural Automation

### SQL Query Coverage ([`sql/03_queries.sql`](sql/03_queries.sql))
- **DDL & Views:** `ALTER TABLE Books ADD COLUMN shelf_code`, `CREATE INDEX`, and `CREATE OR REPLACE VIEW`.
- **DML:** `INSERT` new book + author mapping, subquery-scoped `UPDATE` (+5% Mathematics unit prices), and `DELETE` expired reservations.
- **Joins:** `INNER JOIN`, `LEFT JOIN` (including unborrowed books), `RIGHT JOIN` (including fine-free members), 5-table `JOIN` with `GROUP_CONCAT`, and `SELF-JOIN` (books in the same category published within 3 years).
- **Subqueries:** Scalar (`>` average price), multi-row `NOT IN` (never-issued books), `EXISTS` (members with unpaid fines), and correlated (below-category-average available copies).
- **Aggregates:** `COUNT`, `SUM`, `AVG`, `MIN`, `MAX` with `GROUP BY`, `HAVING`, and `ORDER BY`.

### Procedural SQL & Automation

| Type | Name | Behavior & Parameters | Source |
| :--- | :--- | :--- | :--- |
| **Function** | `fn_calculate_overdue_fine` | Deterministic late-fee calculator (`10.00/day` after `due_date`) | [04_procedures_functions.sql](sql/04_procedures_functions.sql) |
| **Function** | `fn_member_active_borrow_count` | Returns count of active `Issued` / `Overdue` loans for a member | [04_procedures_functions.sql](sql/04_procedures_functions.sql) |
| **Procedure** | `sp_issue_book` | ACID transaction (`FOR UPDATE`): validates status, unpaid fine cap (`<= 500`), quota, stock; inserts issue & fulfills pending reservation (`IN`/`OUT`) | [04_procedures_functions.sql](sql/04_procedures_functions.sql) |
| **Procedure** | `sp_return_book` | Marks issue `Returned`, invokes `fn_calculate_overdue_fine`, records/updates unpaid fine (`IN`/`OUT`) | [04_procedures_functions.sql](sql/04_procedures_functions.sql) |
| **Procedure** | `sp_pay_member_fines` | Applies payment across oldest unpaid fines and returns unused change & remaining balance (`IN`/`INOUT`/`OUT`) | [04_procedures_functions.sql](sql/04_procedures_functions.sql) |
| **Cursor** | `sp_process_overdue_books` | Iterates active `Issued` loans past `p_as_of_date`, marks them `Overdue`, and assesses fines | [05_cursors_triggers.sql](sql/05_cursors_triggers.sql) |
| **Cursor** | `sp_category_utilization_report` | Iterates `Categories` to compute titles, total/loaned/available stock, and utilization `%` | [05_cursors_triggers.sql](sql/05_cursors_triggers.sql) |
| **Triggers** | `trg_before_book_issue_insert` | Blocks `0`-stock, non-`Active` members, or quota breaches (`SIGNAL SQLSTATE '45000'`) | [05_cursors_triggers.sql](sql/05_cursors_triggers.sql) |
| | `trg_after_book_issue_insert` | Decrements `Books.available_copies` and writes to `Library_Audit_Log` | [05_cursors_triggers.sql](sql/05_cursors_triggers.sql) |
| | `trg_after_book_issue_update` | Increments `Books.available_copies` when returned and logs status changes | [05_cursors_triggers.sql](sql/05_cursors_triggers.sql) |
| | `trg_after_fine_insert` / `_update` | Audits every fine assessment and payment transition in `Library_Audit_Log` | [05_cursors_triggers.sql](sql/05_cursors_triggers.sql) |

---

## 🚀 Quick Start

### Prerequisites
- **MySQL Server 8.0+** (verified on MySQL `8.0.42`)
- MySQL CLI (`mysql`) or MySQL Workbench

### Option 1: Run Everything in One Command
Executes schema creation, seed data, queries, procedures, functions, cursors, triggers, and functional verification tests cleanly:

```bash
mysql -u root -p -t < sql/full_project_script.sql
```

### Option 2: Run Step by Step

```bash
mysql -u root -p -t < sql/01_schema.sql
mysql -u root -p -t < sql/02_seed_data.sql
mysql -u root -p -t < sql/03_queries.sql
mysql -u root -p -t < sql/04_procedures_functions.sql
mysql -u root -p -t < sql/05_cursors_triggers.sql
mysql -u root -p -t < sql/06_test_execution.sql
```

### Option 3: Verify Constraint & Trigger Rejections (Edge Cases)
Use `--force` so MySQL continues past intentional constraint/trigger errors (`ERROR 1062`, `1048`, `1452`, `3819`, `1644`, `1451`):

```bash
mysql -u root -p -t --force < sql/07_edge_cases.sql
```

---

## 📸 Execution Screenshots

> All outputs below were captured directly from executing the scripts against **MySQL 8.0.42** (`JIIT` database).

<details open>
<summary><b>Figure 4.1 — Database Tables & Views (<code>SHOW TABLES</code>, <code>vw_active_borrowed_books</code>, <code>vw_member_fine_summary</code>)</b></summary>
<br>

![Tables and Views](screenshots/fig4_1_tables_and_views.png)

</details>

<details>
<summary><b>Figure 4.2 — Five-Table Join with Authors, Category Aggregate Summary & <code>HAVING</code> Unpaid Fines</b></summary>
<br>

![Joins and Aggregates](screenshots/fig4_2_joins_and_aggregates.png)

</details>

<details>
<summary><b>Figure 4.3 — Stored Functions, Transactional Issue/Return Procedures & <code>INOUT</code> Fine Payment</b></summary>
<br>

![Procedures and Functions](screenshots/fig4_3_procedures_and_functions.png)

</details>

<details>
<summary><b>Figure 4.4 — Cursor Overdue Sweep, Category Utilization Report & Trigger Audit Log</b></summary>
<br>

![Cursors and Triggers](screenshots/fig4_4_cursors_and_triggers.png)

</details>

<details>
<summary><b>Figure 4.5 — Edge Cases: Duplicate Key, NULL, FK, CHECK, Trigger <code>SIGNAL</code> & <code>RESTRICT</code> Validation</b></summary>
<br>

![Edge Cases Validation](screenshots/fig4_5_edge_cases_validation.png)

</details>

---

## 📁 Repository Structure

```text
Library-Management-System-DBMS/
├── Library_Management_System_Report_v2.docx   # Complete JIIT-formatted report (TOC, EER, Schema, Results, Conclusion, Appendix)
├── README.md                                  # Project documentation
├── .gitignore                                 # Ignores temporary Office lock files and OS artifacts
├── docs/
│   ├── eer_diagram.png                        # Enhanced Entity-Relationship (EER) diagram
│   ├── er_diagram.mmd                         # Mermaid ER diagram source
│   ├── final_schema_diagram.png               # Final 12-table PK-FK schema diagram
│   └── relational_schema.md                   # Schema specification & 1NF -> BCNF normalization proof
├── screenshots/
│   ├── fig4_1_tables_and_views.png            # Tables & views verification screenshot
│   ├── fig4_2_joins_and_aggregates.png        # Joins & aggregates verification screenshot
│   ├── fig4_3_procedures_and_functions.png    # Functions & stored procedures screenshot
│   ├── fig4_4_cursors_and_triggers.png        # Cursors & audit triggers screenshot
│   └── fig4_5_edge_cases_validation.png       # Constraint & trigger rejection evidence
└── sql/
    ├── 01_schema.sql                          # DDL: JIIT database, 12 tables, constraints & indexes
    ├── 02_seed_data.sql                       # Seed dataset (Members, Books, Authors, Issues, Fines, etc.)
    ├── 03_queries.sql                         # ALTER TABLE, Views, DML, Joins, Subqueries & Aggregates
    ├── 04_procedures_functions.sql            # Stored Functions & ACID Stored Procedures
    ├── 05_cursors_triggers.sql                # Cursor Procedures & BEFORE/AFTER Triggers
    ├── 06_test_execution.sql                  # Functional test suite (TC01-TC08)
    ├── 07_edge_cases.sql                      # Negative constraint & trigger validation tests (EC01-EC08)
    └── full_project_script.sql                # Combined end-to-end script (01-06)
```

---

## 👤 Author & Academic Details

- **Name:** Shivan Mishra  
- **Enrollment No.:** `112610170009`  
- **Program:** Online MCA (Semester 1 • July 2026 Batch)  
- **Institution:** Jaypee Institute of Information Technology (JIIT), Noida  
- **Project Report:** [Library_Management_System_Report_v2.docx](Library_Management_System_Report_v2.docx)
