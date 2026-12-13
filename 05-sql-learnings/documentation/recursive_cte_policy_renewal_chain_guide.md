# Learning Guide: Recursive CTEs for Policy Renewal Chains

**Library:** Project 05 – SQL Learnings & Reference Library  
**Workstream:** 1 – Recursive CTEs  
**Database:** MySQL 8.0+  
**Example table:** `policy_renewal_demo`

## What are we trying to achieve?

Imagine a policy renews each year:

| PolicyID | PolicyReference | PolicySeriesReference | RenewedFromPolicyID | ReportingYear |
|---:|---|---|---:|---:|
| 100 | ABC-TR001-2024 | ABC-TR001 | NULL | 2024 |
| 125 | ABC-TR001-2025 | ABC-TR001 | 100 | 2025 |
| 148 | ABC-TR001-2026 | ABC-TR001 | 125 | 2026 |
| 177 | ABC-TR001-2027 | ABC-TR001 | 148 | 2027 |

Each renewal points back to the policy it renewed from.

- Policy 100 is the original policy, so it has no predecessor.
- Policy 125 was renewed from policy 100.
- Policy 148 was renewed from policy 125.
- Policy 177 was renewed from policy 148.

The business question is:

**Starting with the original ABC-TR001 policy, can SQL follow the links and return every subsequent renewal?**

A normal join can connect a known number of tables. A recursive CTE lets SQL repeat the same relationship-matching step until there are no more matching rows.

---

## 1. Understand the relationship before the SQL

The important column is `RenewedFromPolicyID`.

It stores the `PolicyID` of the previous policy. It is a self-referencing relationship: a column in the policy table points to another row in that same table.

For example:

```text
Policy 100
    ↑
Policy 125 (RenewedFromPolicyID = 100)
    ↑
Policy 148 (RenewedFromPolicyID = 125)
    ↑
Policy 177 (RenewedFromPolicyID = 148)
```

Read the arrows as “this policy was renewed from the policy below it”.

The foreign key checks that a non-NULL `RenewedFromPolicyID` refers to an existing `PolicyID`. It does not find the predecessor or populate the column for us. That business logic must be handled separately, for example by a stored procedure.

## 2. The overall shape of a recursive CTE

A recursive CTE has three main parts:

1. **Anchor member** – finds the row or rows where the search starts.
2. **Recursive member** – finds the next related rows, using the results already found.
3. **Final SELECT** – displays the accumulated results.

The general pattern is:

```sql
WITH RECURSIVE CTE_Name AS
(
    -- Anchor member: where do we start?

    SELECT ...

    UNION ALL

    -- Recursive member: what is connected to what we have found?

    SELECT ...
    FROM SomeTable
    INNER JOIN CTE_Name
        ON ...
)
SELECT *
FROM CTE_Name;
```

The CTE name is a temporary named result set that the recursive member can refer back to while the query runs. It is not a permanent table.

## 3. Piece one – the opening statement

```sql
WITH RECURSIVE PolicyRenewalChain AS
(```

- `WITH` introduces a common table expression (CTE).
- `RECURSIVE` tells MySQL that this CTE is allowed to refer to itself.
- `PolicyRenewalChain` is the name we give this temporary result set.
- The opening parenthesis contains the anchor and recursive parts.

**Think about it:** We are defining a temporary result set that will gradually build a policy renewal chain.

## 4. Piece two – the anchor member

```sql
SELECT
    PolicyID,
    PolicyReference,
    PolicySeriesReference,
    RenewedFromPolicyID,
    ReportingYear,
    WrittenPremium,
    0 AS RenewalLevel

FROM policy_renewal_demo

WHERE PolicySeriesReference = 'ABC-TR001'
  AND RenewedFromPolicyID IS NULL
```

The anchor is the starting point. It is not recursive; it runs first to identify the initial row or rows.

### What does each part do?

- `FROM policy_renewal_demo` – reads the policy records.
- `WHERE PolicySeriesReference = 'ABC-TR001'` – selects the renewal series we want to investigate.
- `AND RenewedFromPolicyID IS NULL` – selects the original policy in that series, which has no predecessor.
- `0 AS RenewalLevel` – creates a calculated column to label the starting row as level zero.

With the sample data, the anchor returns policy 100.

| PolicyID | RenewedFromPolicyID | ReportingYear | RenewalLevel |
|---:|---:|---:|---:|
| 100 | NULL | 2024 | 0 |

**Important:** `RenewalLevel` is not a stored column in the table. We create it in the query to help us see how far along the chain each row is.

## 5. Piece three – UNION ALL

```sql
UNION ALL
```

This separates the anchor member from the recursive member.

The anchor supplies the initial result. The recursive member adds rows it discovers by following the relationship.

Why `UNION ALL`?

- It appends the rows found by the recursive member.
- It does not perform the duplicate-removal work associated with `UNION`.
- It is commonly used in recursive CTEs because each step is intended to add the next related rows.

The two SELECT statements must return the same number of columns, in the same order, with compatible data types. This is why both parts select the policy fields and the calculated renewal level.

## 6. Piece four – the recursive member

```sql
SELECT
    P.PolicyID,
    P.PolicyReference,
    P.PolicySeriesReference,
    P.RenewedFromPolicyID,
    P.ReportingYear,
    P.WrittenPremium,
    PRC.RenewalLevel + 1

FROM policy_renewal_demo P

INNER JOIN PolicyRenewalChain PRC
    ON P.RenewedFromPolicyID = PRC.PolicyID
```

This is the part that repeats.

First, notice the aliases:

- `P` represents the policy table.
- `PRC` represents the rows already found in the recursive CTE.

The join condition is the key:

```sql
ON P.RenewedFromPolicyID = PRC.PolicyID
```

In plain English:

**Find a policy whose predecessor ID matches the ID of a policy we have already found.**

Let's walk through that carefully.

### First recursive pass

The anchor found policy 100.

SQL looks for a row in `policy_renewal_demo` where:

```text
RenewedFromPolicyID = 100
```

It finds policy 125.

The new row's renewal level is calculated from the previous row:

```sql
PRC.RenewalLevel + 1
```

So policy 125 gets level 1.

### Second recursive pass

The latest row found is policy 125.

SQL now looks for a policy where:

```text
RenewedFromPolicyID = 125
```

It finds policy 148, which gets level 2.

### Third recursive pass

SQL looks for a policy where:

```text
RenewedFromPolicyID = 148
```

It finds policy 177, which gets level 3.

### What happens next?

SQL looks for another policy whose `RenewedFromPolicyID` is 177. If there is no match, that recursive pass returns no new rows and recursion stops.

This is the central idea: **each pass uses the rows found so far to find the next connected rows.**

## 7. See the recursion as a sequence

| Pass | Policy already found | SQL searches for | New policy found | New level |
|---:|---:|---|---:|---:|
| Anchor | – | Original policy in series | 100 | 0 |
| 1 | 100 | RenewedFromPolicyID = 100 | 125 | 1 |
| 2 | 125 | RenewedFromPolicyID = 125 | 148 | 2 |
| 3 | 148 | RenewedFromPolicyID = 148 | 177 | 3 |
| 4 | 177 | RenewedFromPolicyID = 177 | No match | – |

The table illustrates the logical progression. MySQL manages these recursive passes; we do not write a separate SELECT for each renewal year.

## 8. Piece five – the final output

```sql
SELECT
    PolicyID,
    RenewedFromPolicyID,
    PolicyReference,
    ReportingYear,
    WrittenPremium,
    RenewalLevel

FROM PolicyRenewalChain

ORDER BY ReportingYear;
```

Once the recursive CTE has built its result, this final SELECT chooses which columns to display.

- `FROM PolicyRenewalChain` – reads the completed temporary result.
- `ORDER BY ReportingYear` – displays the rows in reporting-year order.

The final output should look like this:

| PolicyID | RenewedFromPolicyID | PolicyReference | ReportingYear | WrittenPremium | RenewalLevel |
|---:|---:|---|---:|---:|---:|
| 100 | NULL | ABC-TR001-2024 | 2024 | 1,000.00 | 0 |
| 125 | 100 | ABC-TR001-2025 | 2025 | 1,200.00 | 1 |
| 148 | 125 | ABC-TR001-2026 | 2026 | 1,350.00 | 2 |
| 177 | 148 | ABC-TR001-2027 | 2027 | 1,500.00 | 3 |

The premium values are illustrative sample values. Your actual output depends on the data in your table.

## 9. The complete query

Now that we have broken it into pieces, here is the full query in one place.

```sql
WITH RECURSIVE PolicyRenewalChain AS
(
    -- ANCHOR: Find original policy
    SELECT
        PolicyID,
        PolicyReference,
        PolicySeriesReference,
        RenewedFromPolicyID,
        ReportingYear,
        WrittenPremium,
        0 AS RenewalLevel

    FROM policy_renewal_demo

    WHERE PolicySeriesReference = 'ABC-TR001'
      AND RenewedFromPolicyID IS NULL

    UNION ALL

    -- RECURSIVE MEMBER: Find subsequent renewals
    SELECT
        P.PolicyID,
        P.PolicyReference,
        P.PolicySeriesReference,
        P.RenewedFromPolicyID,
        P.ReportingYear,
        P.WrittenPremium,
        PRC.RenewalLevel + 1

    FROM policy_renewal_demo P

    INNER JOIN PolicyRenewalChain PRC
        ON P.RenewedFromPolicyID = PRC.PolicyID
)

-- FINAL OUTPUT
SELECT
    PolicyID,
    RenewedFromPolicyID,
    PolicyReference,
    ReportingYear,
    WrittenPremium,
    RenewalLevel

FROM PolicyRenewalChain

ORDER BY ReportingYear;
```

## 10. Important design considerations

The example is deliberately small, but real renewal data needs some safeguards.

### A. Keep the traversal within the intended series

The anchor filters to `ABC-TR001`. The recursive join follows predecessor IDs. If the data contains an incorrect cross-series link, the recursive member could follow it into another series.

One possible additional condition is:

```sql
ON P.RenewedFromPolicyID = PRC.PolicyID
AND P.PolicySeriesReference = PRC.PolicySeriesReference
```

This helps ensure that each next policy belongs to the same series as the row it follows. It does not replace proper data-quality validation.

### B. What if there are two renewals from the same policy?

The relationship can branch. For example, two rows might both have `RenewedFromPolicyID = 100`.

The recursive CTE would return both branches. That may be correct for some business processes, but a normal annual renewal chain would usually need a rule preventing unintended multiple successors.

### C. What if the data contains a cycle?

A cycle is an invalid loop in the relationship, such as policy 100 eventually pointing back to a later policy in its own chain. Recursive queries need protection against bad relationship data.

MySQL applies a recursion-depth limit (controlled by `cte_max_recursion_depth`, which defaults to 1000). Do not treat that limit as a substitute for validating the renewal relationships.

### D. Is RenewalLevel the same as ReportingYear?

No.

- `ReportingYear` is business data stored against the policy.
- `RenewalLevel` is calculated by the query to show the number of steps from the anchor.

A policy could be at renewal level 2 without its reporting year necessarily being 2026.

### E. Why use an explicit predecessor ID instead of relying only on LAG?

A window function such as `LAG()` can identify the previous row according to a chosen sort order. That is useful for analysis and validation.

However, `LAG()` infers the predecessor from ordering. `RenewedFromPolicyID` stores the actual relationship. If the business needs to know exactly which policy was renewed, an explicit relationship is generally stronger.

## 11. Learning exercises

Try these in MySQL rather than simply reading the answers. The aim is to explain the logic in your own words.

### Exercise 1 – The anchor

1. What does the anchor member identify?
2. Why do we use `RenewedFromPolicyID IS NULL`?
3. What would happen if the anchor returned two original policies?

### Exercise 2 – The join

Look only at this line:

```sql
ON P.RenewedFromPolicyID = PRC.PolicyID
```

1. Which table contains the new policy row?
2. Which result contains the policy already found?
3. Why are we comparing the predecessor ID to the existing policy ID?

### Exercise 3 – The level

1. Why does the anchor start at level zero?
2. What does `PRC.RenewalLevel + 1` do?
3. What level would the 2028 renewal have if it followed the 2027 policy?

### Exercise 4 – Change the starting point

Change the anchor so that it starts with policy 125 rather than the original policy.

What rows do you expect to see? Why?

### Exercise 5 – Test the relationship

Add another sample renewal row to the table, linked to policy 177. Run the query again.

Can you explain why the new row appears without changing the recursive SQL?

---

## 12. The key concepts to remember

| Concept | Its job |
|---|---|
| `WITH RECURSIVE` | Allows the CTE to refer to itself |
| Anchor member | Finds the starting row or rows |
| `UNION ALL` | Combines the anchor and recursive results |
| Recursive member | Finds the next related rows |
| Self-referencing join | Follows the predecessor-to-successor relationship |
| `RenewalLevel + 1` | Counts the steps from the starting row |
| Final SELECT | Displays the accumulated result |

**The big takeaway:** A recursive CTE is not guessing what comes next. We define the starting point, define the relationship that identifies the next row, and SQL repeats that relationship-matching process until no further rows are found.

---

*Learning note: This guide uses a small demonstration table. Before applying the pattern to the main insurance database, we will review its actual renewal rules, data constraints, and test cases.*
