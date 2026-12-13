# Project 06 — Advanced SQL Training Programme

**Programme:** December 2026 – July 2027  
**Platform:** MySQL  
**Purpose:** Build confidence, fluency and independence in advanced SQL through structured learning, repeated practice and realistic business problems.

Project 06 is a dedicated learning programme. It is separate from:

- **Project 05 — Advanced SQL & Database Automation:** practical database development, renewal chains, stored procedures, triggers and controls.
- **Project 07 — Binder Triangles:** insurance binder, premium and claims development analytics.

The programme uses ten subject areas as its curriculum. The aim is not simply to complete exercises, but to understand how to select, combine, test and explain SQL techniques in response to business requirements.

---

## Learning objectives

By the end of the programme, the learner should be able to:

- Break down an ambiguous business requirement into clear query stages.
- Identify the grain of each dataset before joining or aggregating.
- Select appropriate SQL techniques and explain why they fit the problem.
- Build and debug complex, multi-stage queries independently.
- Validate results, investigate unexpected figures and explain limitations.
- Apply advanced SQL to realistic insurance and business-analysis scenarios.
- Explain and defend technical decisions clearly.

## The ten training subjects

### 01 — Common Table Expressions (CTEs)
- Single and multiple CTEs; sequential and interconnected CTEs.
- CTEs referencing multiple earlier CTEs.
- CTEs using joins, aggregation, CASE, EXISTS and NOT EXISTS.
- CTEs with window functions.
- Recursive CTEs and multiple recursive CTE patterns.
- CTEs for validation, reconciliation and reporting.

### 02 — Subqueries and Derived Tables
- Scalar, correlated, nested and multiple subqueries.
- Subqueries in SELECT, FROM, WHERE and HAVING.
- EXISTS, NOT EXISTS, IN, NOT IN, ANY and ALL.
- Derived tables and comparisons with JOIN-based approaches.

### 03 — Window Functions
- ROW_NUMBER, RANK, DENSE_RANK, LAG, LEAD, FIRST_VALUE, LAST_VALUE and NTILE.
- SUM, AVG and COUNT OVER.
- Running totals, moving averages and rolling 12-month calculations.
- Percentage of total, multiple partitions and window frames.
- Combining multiple window functions.

### 04 — Complex JOIN Techniques
- Multi-table and multi-condition joins.
- Joining aggregated datasets and working across different grains.
- Self joins, multiple self joins and CROSS JOIN.
- LEFT JOIN with NULL filtering; anti-joins and semi-joins.
- FULL OUTER JOIN where supported, date-range joins and many-to-many relationships.
- Preventing unintended row multiplication and duplicate results.

### 05 — Advanced Aggregation
- Multiple GROUP BY levels and conditional aggregation.
- SUM(CASE WHEN), COUNT(DISTINCT) and multi-stage aggregation.
- Aggregation inside CTEs and aggregation followed by window functions.
- HAVING, ROLLUP, CUBE and GROUPING SETS where supported.
- Pivoting with CASE and dynamic reporting periods.

### 06 — Set Operations
- UNION and UNION ALL.
- INTERSECT and EXCEPT where supported.
- Comparing datasets and identifying missing records.
- Combining transaction sources and reconciling data across systems.

### 07 — Advanced Business Logic Queries
- Policy renewals, gaps and overlaps in policy periods.
- Year-on-year premium movements and loss ratios.
- Broker performance against portfolio averages.
- Claims development and unusual transaction analysis.
- Duplicate detection, premium/cash reconciliation and missing settlements.
- Commission, brokerage, actual-versus-target, ranking, cohort and outlier analysis.

### 08 — Advanced Data Transformation
- CASE and nested CASE.
- COALESCE, NULLIF and IFNULL.
- CAST and CONVERT.
- DATE_FORMAT, DATE_ADD and DATE_SUB.
- String manipulation, CONCAT, GROUP_CONCAT and REGEXP.
- JSON functions, conditional date logic and calendar tables.

### 09 — Complex Query Design Patterns
- Multiple CTEs combined with joins.
- CTEs with correlated subqueries, EXISTS and NOT EXISTS.
- CTEs with conditional aggregation and UNION ALL.
- Multiple CTEs with ranking and running totals.
- Recursive CTEs with self joins.
- Window functions combined with aggregation and CASE.
- Multi-stage reconciliation, data-quality and reporting patterns.

### 10 — Database Automation and Performance
- Stored procedures, parameters and variables.
- IF/ELSE, loops and cursors.
- Transactions and error handling.
- Triggers, temporary tables and views.
- Indexing, EXPLAIN, query plans and optimisation.
- Auditing and logging.

---

## Monthly roadmap

| Month | Subjects | Main focus |
|---|---|---|
| December 2026 | 01 — CTEs | Multiple CTEs, recursive CTEs and complex query construction |
| January 2027 | 02 and 03 | Subqueries, derived tables and window functions |
| February 2027 | 04 and 05 | Complex joins, aggregation, grain and duplicate prevention |
| March 2027 | 06 and 08 | Set operations, transformation and data cleansing |
| April 2027 | 07 | Business logic, insurance calculations and reconciliation |
| May 2027 | 09 | Complex query patterns and multi-stage analysis |
| June 2027 | 10 | Stored procedures, transactions, automation and performance |
| July 2027 | All subjects | Integrated challenges, portfolio work and final assessment |

Power BI and management reporting may be used as practical applications, particularly for integrated exercises. They are supporting applications rather than additional core syllabus subjects.

---

## How each subject will be learned

1. **Understand:** discuss the purpose of the technique, its syntax, strengths and limitations.
2. **Guided practice:** work through examples in small stages, explaining what each stage does.
3. **Independent practice:** translate a business requirement into SQL with minimal prompting.
4. **Business challenge:** combine techniques in a realistic insurance or operational scenario.
5. **Test and review:** validate the output, investigate errors and explain the design decisions.

### Working principles

- Start with the business requirement before writing SQL.
- Establish the grain of each dataset before joining it.
- The learner chooses the approach and writes the SQL.
- Coaching should challenge reasoning and support debugging rather than simply provide a finished query.
- Use realistic insurance, underwriting, premium, claims and broker examples.
- Reuse earlier scripts as reference material where useful, without relying on them as a substitute for understanding.
- Progress according to demonstrated understanding, not the number of exercises completed.

---

## Revision and retention — a core programme rule

**Every subject will be revisited throughout the programme. We will not treat a topic as finished just because its month has ended.**

The revision cycle will be:

1. **Initial learning:** understand the technique and practise it.
2. **Next session:** briefly recap the previous subject.
3. **Following week:** complete a short exercise without looking at previous scripts.
4. **Around one month later:** revisit it in a more demanding business scenario.
5. **Later modules:** combine the earlier technique with newly learned subjects.

Examples:
- January window-function exercises will bring back December's multiple CTE techniques.
- February join and aggregation exercises will revisit CTEs and window functions.
- Later reconciliation and reporting challenges will combine several earlier subjects.

From time to time, exercises will deliberately avoid naming the SQL technique required. The learner must identify the appropriate approach from the business requirement.

### Retention checks

Revision exercises should test whether the learner can:
- Explain the business problem and required output.
- Identify the correct data grain.
- Select an appropriate SQL approach.
- Write or reconstruct the query without copying an earlier solution.
- Validate the result and explain why it is correct.

The aim is long-term retention, independent problem-solving and the ability to explain and defend technical decisions.

---

## December starting module — Subject 01: CTEs

The first module will cover:
- Single and multiple CTEs.
- Sequential CTEs.
- CTEs referencing more than one earlier CTE.
- CTEs with aggregations, window functions and CASE.
- EXISTS and NOT EXISTS within multi-stage queries.
- Recursive CTEs.
- Multi-stage reporting and reconciliation.

**First major challenge:** build a query with four or five interconnected CTEs, each performing a clearly defined business function. The learner will explain the purpose and grain of each stage before writing the SQL.

---

## Suggested project structure

As the programme develops, keep monthly work organised consistently:

```text
06-advanced-sql-training/
├── README.md
├── learning-roadmap.md
├── december-ctes/
├── january-subqueries-windows/
├── february-joins-aggregation/
├── march-set-operations-transformation/
├── april-business-logic/
├── may-complex-query-patterns/
├── june-automation-performance/
└── july-final-assessments/
```

Each monthly folder can contain learning notes, practice exercises, business scenarios, SQL scripts, completed challenges and lessons learned.

## Definition of success

The programme will be successful when the learner can independently interpret a business requirement, design and write a robust SQL solution, validate its output, and clearly explain the reasoning behind it — while retaining and applying techniques learned in earlier months.
