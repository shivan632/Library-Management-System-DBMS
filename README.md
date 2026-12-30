# Library Management System — DBMS Lab Project

**Institution:** Jaypee Institute of Information Technology (JIIT), Noida  
**Course:** Database Management System Lab (`DBMS LAB`)  
**Target DBMS:** MySQL 8.0 (`JIIT` database)  
**Author:** Shivan Mishra (`112610170009`)

---

## Project Overview
A normalized **3NF / BCNF** relational database application for managing library operations, including multi-copy book inventory, member borrowing quotas across Student (`3` books), Faculty (`6` books), and Staff roles, circulation lifecycles, reservations, overdue fine calculation (`10.00/day`), cursor-based batch processing, and automated trigger audit logging.

---

## Repository Structure

```text
.
├── Library_Management_System_Report_v2.docx   # Complete JIIT-formatted project report
├── docs/
│   ├── eer_diagram.png                        # Enhanced Entity-Relationship (EER) diagram
│   ├── er_diagram.mmd                         # Mermaid ER diagram source
│   ├── final_schema_diagram.png               # Final 12-table PK-FK relational schema diagram
│   └── relational_schema.md                   # Relational schema & 1NF -> BCNF normalization notes
├── screenshots/
│   ├── fig4_1_tables_and_views.png            # Tables & views execution output
│   ├── fig4_2_joins_and_aggregates.png        # Joins, subqueries & aggregates output
│   ├── fig4_3_procedures_and_functions.png    # Stored functions & transactional procedures output
│   ├── fig4_4_cursors_and_triggers.png        # Cursor sweep, utilization report & audit log
│   └── fig4_5_edge_cases_validation.png       # Constraint & trigger error validation evidence
└── sql/
    ├── 01_schema.sql                          # DDL: Database JIIT, 12 tables, constraints & indexes
    ├── 02_seed_data.sql                       # Sample dataset across all tables
    ├── 03_queries.sql                         # ALTER TABLE, Views, DML, Joins, Subqueries & Aggregates
    ├── 04_procedures_functions.sql            # Stored Functions & ACID Stored Procedures
    ├── 05_cursors_triggers.sql                # Cursor-based procedures & BEFORE/AFTER triggers
    ├── 06_test_execution.sql                  # Functional verification script
    ├── 07_edge_cases.sql                      # Negative constraint & trigger validation tests
    └── full_project_script.sql                # Combined end-to-end execution script (01-06)
```

---

## Key Database Concepts Implemented
- **EER Modeling & BCNF Normalization:** Disjoint partial specialization (`Members` → `Student_Members`, `Faculty_Members`) and M:N resolution (`Book_Authors`) across 12 tables.
- **SQL Queries:** `ALTER TABLE`, views (`vw_active_borrowed_books`, `vw_member_fine_summary`), `INSERT`/`UPDATE`/`DELETE`, `INNER`/`LEFT`/`RIGHT`/5-table/self-joins, scalar/`NOT IN`/`EXISTS`/correlated subqueries, and `GROUP BY`/`HAVING` aggregates.
- **Stored Functions & Transactional Procedures:** `fn_calculate_overdue_fine`, `fn_member_active_borrow_count`, `sp_issue_book`, `sp_return_book`, and `sp_pay_member_fines` (`IN`/`OUT`/`INOUT` parameters, `FOR UPDATE` row locks, `GET DIAGNOSTICS` + `ROLLBACK`).
- **Cursors & Triggers:** `sp_process_overdue_books`, `sp_category_utilization_report`, `BEFORE INSERT` validation trigger (`SIGNAL SQLSTATE '45000'`), and `AFTER INSERT`/`UPDATE` inventory & `Library_Audit_Log` triggers.

---

## How to Run (MySQL 8.0)

```bash
mysql -u root -p < sql/full_project_script.sql
```

To run the edge-case validation tests:

```bash
mysql -u root -p --force < sql/07_edge_cases.sql
```
