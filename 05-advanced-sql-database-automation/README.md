# Project 05 — Advanced SQL & Database Automation

## Project overview

An insurance-focused SQL development project exploring advanced relational database techniques and the automation of policy lifecycle processes.

The project will use a synthetic insurance portfolio to investigate how database relationships can be navigated, how policy renewal chains can be maintained, and how stored procedures, recursive CTEs and triggers can support controlled, auditable operations.

The work will be developed incrementally in MySQL 8.0+ and documented through business requirements, data models, SQL scripts, test cases and implementation notes.

**Project status: Initiated — design and learning exercises in progress.** The scope below describes planned work; it does not imply that the database objects or automation have already been implemented.

## Business objectives

- Understand and implement self-referencing relationships, including policy renewal lineage.
- Trace multi-level relationships between brokers, businesses, binders and policies.
- Use recursive CTEs to explore hierarchies, renewal chains and generated sequences.
- Develop stored procedures for controlled policy creation and renewal processing.
- Use triggers selectively for audit and data-integrity requirements.
- Apply transactions, validation, error handling and rollback to database operations.
- Test the resulting processes and demonstrate how they support insurance business requirements.

## Planned workstreams

### 1. Recursive SQL

- Understand anchor members and recursive members.
- Build organisational hierarchy queries.
- Trace policy renewal chains using a self-referencing foreign key.
- Generate date or reporting-period sequences.
- Consider cycle prevention, missing links and recursion limits.

### 2. Graph-style SQL and relationship traversal

Explore connected insurance entities and the paths between them, including:

- Broker to business to policy.
- Binder to policy.
- Business, broker and binder relationships.
- Multi-level joins and relationship cardinality.
- Identification of missing, ambiguous or inconsistent relationships.

The actual join paths will be determined from the implemented foreign keys and business rules rather than assumed from entity names.

### 3. Stored procedures and policy lifecycle automation

Develop controlled procedures for:

- Creating new business policies.
- Creating renewal policies from an existing policy.
- Carrying forward appropriate policy attributes.
- Setting the predecessor relationship through `RenewedFromPolicyID`.
- Validating the source policy and preventing invalid or duplicate renewals.
- Recording process outcomes and handling errors.

The design will distinguish database validation constraints from business logic. A foreign key can validate that a referenced policy exists; it does not decide which policy should be renewed or populate the predecessor ID automatically.

### 4. Triggers and audit history

- Understand MySQL `BEFORE` and `AFTER` triggers.
- Capture selected policy changes for audit purposes.
- Explore how triggers interact with stored procedures and transactions.
- Establish when trigger-based automation is appropriate and when explicit procedure logic is clearer.

### 5. Controls, testing and reporting

- Transaction boundaries, `COMMIT` and `ROLLBACK`.
- Error handling and validation.
- Duplicate prevention and idempotency.
- Renewal-chain integrity checks.
- Audit and reconciliation queries.
- Conditional aggregation and dynamic reporting matrices.

## Initial data model

The project will begin with a focused policy renewal model containing:

| Column | Purpose |
|---|---|
| `PolicyID` | Primary key identifying the policy record |
| `PolicyReference` | Business-facing policy reference |
| `PolicySeriesReference` | Groups policies belonging to the same renewal series |
| `RenewedFromPolicyID` | Nullable self-referencing foreign key to the immediately preceding policy |
| `ReportingYear` | Reporting or underwriting year |
| `WrittenPremium` | Written premium for the policy |

Two different concepts will be retained:

- `PolicySeriesReference` identifies the wider policy series.
- `RenewedFromPolicyID` identifies the immediate predecessor in the renewal chain.

For new business, `RenewedFromPolicyID` will be NULL. For a renewal, the creation process will set it to the previous policy's `PolicyID`. The foreign key will enforce referential integrity, while the stored procedure or calling application will implement the renewal business process.

## Development approach

The project will be built in small, testable stages:

1. Confirm the business requirements and relationship rules.
2. Create the initial MySQL schema and sample data.
3. Explore recursive CTEs and validate the renewal chain.
4. Build relationship-traversal queries across the insurance entities.
5. Design and implement policy creation and renewal procedures.
6. Add appropriate trigger-based audit controls.
7. Test valid, invalid, duplicate and edge-case scenarios.
8. Document the final design, process flows, test evidence and lessons learned.

Each stage will include the business question, expected result, SQL implementation and validation. Design decisions and limitations will be recorded rather than hidden.

## Planned deliverables

- Business requirements and acceptance criteria.
- Entity relationship diagram.
- SQL table and constraint scripts.
- Recursive CTE exercises and renewal-lineage queries.
- Stored procedures for new business and renewals.
- Trigger and audit-history scripts.
- Test scenarios and results.
- Process flow and technical design documentation.
- Reporting queries demonstrating policy lineage and premium movement.

## Skills and technologies

MySQL 8.0+, SQL, recursive CTEs, self-referencing foreign keys, relational modelling, graph-style relationship traversal, stored procedures, triggers, transaction management, error handling, audit design, data validation and insurance policy lifecycle analysis.

## Repository structure

Planned structure as the project develops:

```text
05-advanced-sql-database-automation/
├── README.md
├── sql/
│   ├── 01_schema_and_sample_data.sql
│   ├── 02_recursive_ctes.sql
│   ├── 03_relationship_traversal.sql
│   ├── 04_policy_creation_procedures.sql
│   ├── 05_triggers_and_audit.sql
│   └── 06_testing_and_reconciliation.sql
└── documentation/
    ├── business_requirements.md
    ├── data_model.md
    ├── process_flows.md
    └── test_plan.md
```


## Learning articles

The following standalone guides document the practical SQL exercises completed during this project:

- [Recursive CTEs for Policy Renewal Chains](documentation/recursive_cte_policy_renewal_chain_guide.md) — anchor and recursive members, self-referencing policy relationships, renewal levels and traversal considerations.
- [FIND_IN_SET() for Recursive CTE Path Tracking](documentation/find_in_set_recursive_cte_path_tracking.md) — comma-separated visited paths, branching renewal chains and path-level cycle prevention.
- [MySQL Triggers for Automatic Policy Auditing](documentation/mysql_triggers_policy_audit_guide.md) — row-level trigger behaviour, NEW and OLD values, and an AFTER INSERT audit example.
