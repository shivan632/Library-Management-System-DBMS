# Library Management System — Relational Schema & Normalization

## 1. EER Modeling Decisions
- **Superclass / Subtype Specialization**: `Members` acts as the superclass capturing common attributes (`member_id`, `full_name`, `email`, `phone`, `member_type`, `max_books_allowed`, `join_date`, `membership_expiry`, `status`). It uses a **disjoint, partial specialization** (`d`) into `Student_Members` (`enrollment_no`, `program`, `semester`) and `Faculty_Members` (`employee_code`, `department`, `designation`). Staff members share only superclass attributes without a separate subtype table.
- **Many-to-Many (M:N) Resolution**: A book can have multiple authors and an author can write multiple books. `Book_Authors` resolves this M:N relationship with a composite primary key `(book_id, author_id)` and a descriptive relationship attribute `author_role`.
- **Cardinalities & Participation**:
  - `Categories (1,1)` — `Books (0,N)` (total participation on `Books`)
  - `Publishers (1,1)` — `Books (0,N)` (total participation on `Books`)
  - `Members (0,N)` — `Book_Issues (1,1)` and `Books (0,N)` — `Book_Issues (1,1)`
  - `Book_Issues (0,N)` — `Fines (1,1)`

---

## 2. Relational Schema (3NF / BCNF)
- **Members**(**`member_id`**, `full_name`, `email`, `phone`, `member_type`, `max_books_allowed`, `join_date`, `membership_expiry`, `status`)
- **Student_Members**(**`member_id`** -> `Members`, `enrollment_no`, `program`, `semester`)
- **Faculty_Members**(**`member_id`** -> `Members`, `employee_code`, `department`, `designation`)
- **Categories**(**`category_id`**, `category_name`, `aisle_location`, `description`)
- **Publishers**(**`publisher_id`**, `publisher_name`, `country`, `contact_email`)
- **Authors**(**`author_id`**, `first_name`, `last_name`, `nationality`, `birth_year`)
- **Books**(**`book_id`**, `isbn`, `title`, `category_id` -> `Categories`, `publisher_id` -> `Publishers`, `publication_year`, `edition`, `shelf_code`, `total_copies`, `available_copies`, `unit_price`)
- **Book_Authors**(**`book_id`** -> `Books`, **`author_id`** -> `Authors`, `author_role`)
- **Book_Issues**(**`issue_id`**, `book_id` -> `Books`, `member_id` -> `Members`, `issue_date`, `due_date`, `return_date`, `issue_status`)
- **Reservations**(**`reservation_id`**, `book_id` -> `Books`, `member_id` -> `Members`, `reservation_date`, `expiry_date`, `reservation_status`)
- **Fines**(**`fine_id`**, `issue_id` -> `Book_Issues`, `member_id` -> `Members`, `fine_amount`, `fine_reason`, `paid_status`, `assessed_date`, `paid_date`)
- **Library_Audit_Log**(**`log_id`**, `table_name`, `action_type`, `record_id`, `member_id`, `details`, `changed_at`)

---

## 3. Normalization Summary
1. **Initial Universal Relation (`Library_Raw`)**:
   `Library_Raw(issue_id, book_id, isbn, title, category_id, category_name, aisle_location, publisher_id, publisher_name, author_ids_list, author_names_list, member_id, full_name, email, member_type, enrollment_no, employee_code, issue_date, due_date, return_date, fine_amount)`
2. **1NF**: Eliminated multi-valued `author_ids_list` / `author_names_list` by separating `Authors` and `Book_Authors` so every cell is atomic.
3. **2NF**: Removed partial dependencies on composite keys (e.g., `(book_id, author_id)` -> `author_role`, while `book_id` alone determines `title`, `isbn`, `unit_price`, and `author_id` alone determines `first_name`, `last_name`).
4. **3NF / BCNF**: Removed transitive dependencies:
   - `book_id -> category_id -> category_name, aisle_location` (extracted `Categories`)
   - `book_id -> publisher_id -> publisher_name, country` (extracted `Publishers`)
   - `issue_id -> member_id -> full_name, email, member_type` (extracted `Members`)
   - Subtype-specific attributes (`enrollment_no, program, semester` and `employee_code, department, designation`) separated into `Student_Members` and `Faculty_Members` to eliminate NULL-heavy sparse columns.
5. **Lossless-Join & Dependency Preservation**: Every decomposition shares a superkey/foreign key (`member_id`, `category_id`, `publisher_id`, `book_id`, `author_id`, `issue_id`), guaranteeing lossless reconstruction via natural joins and preserving all functional dependencies inside individual tables.
