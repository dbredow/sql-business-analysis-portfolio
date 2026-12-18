# Project 05 — SQL Learnings & Reference Library

A growing library of standalone SQL learning notes collected across the portfolio.

Unlike the applied projects, this section is organised by SQL concept rather than by business project. Each guide explains the business problem, the SQL pattern, how each component works, common mistakes, validation points and practice exercises. Examples may come from insurance, but the techniques are reusable.

## Learning guides

### Joins and existence tests
- [LEFT JOIN vs EXISTS — Asking the Business Question First](documentation/left_join_vs_exists_business_question_first.md) — compare JOIN, LEFT JOIN, EXISTS and NOT EXISTS; understand one-to-many duplication, ON versus WHERE, aggregation CTEs and choosing a pattern from the reporting requirement.

### Recursive SQL and path tracking
- [Recursive CTEs for Policy Renewal Chains](documentation/recursive_cte_policy_renewal_chain_guide.md) — anchor and recursive members, self-referencing relationships and renewal lineage.
- [FIND_IN_SET() for Recursive CTE Path Tracking](documentation/find_in_set_recursive_cte_path_tracking.md) — tracking visited IDs and preventing repeated traversal along a path.

### Triggers and audit controls
- [MySQL Triggers for Policy Auditing](documentation/mysql_triggers_policy_audit_guide.md) — trigger timing, OLD and NEW values, and audit logging.

### Date and time calculations
- [TIMESTAMPDIFF() and Development Month](documentation/timestampdiff_development_month.md) — date differences, MAKEDATE(), elapsed months and one-based development-period numbering.

### Window functions
- [Cumulative Window Functions](documentation/cumulative_window_functions.md) — SUM() OVER(), PARTITION BY, ORDER BY and window frames for running totals.

### Conditional logic and pivoting
- [CASE WHEN – Turning Business Rules into Data](documentation/case_when_business_logic.md) — conditional expressions, transaction classification and performance indicators.
- [Conditional Aggregation – Pivoting YOA Rows into Columns](documentation/conditional_aggregation_pivot_yoa.md) — using SUM(CASE WHEN...) to reshape development data into YOA columns, with important grain and ratio checks.

## How this library will grow

New topics will be added as we learn them, including:
- CTEs and multiple CTEs
- Recursive CTEs and hierarchy traversal
- Joins, relationship cardinality and data grain
- Aggregation, conditional aggregation and HAVING
- Date functions and period calculations
- Window functions, ranking and running totals
- Stored procedures, transactions and error handling
- Data validation, exceptions and audit controls

The aim is to keep each topic independently understandable and reusable, with links to applied portfolio examples where useful.

## Related applied projects

- [Project 02 — Insurance Portfolio Analytics](../02-insurance-portfolio-analytics/) — portfolio database and management reporting.
- [Project 04 — Insurance Data Cleansing Pipeline](../04-insurance-data-cleansing/) — staging, validation and exception handling.
- [Project 07 — Binder Triangles](../07-binder-triangles/) — practical use of development periods and cumulative calculations.

**Learning principle:** Understand the business question and the grain of the data first; then build, explain and validate the SQL.
