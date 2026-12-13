# Learning Guide: FIND_IN_SET() for Recursive CTE Path Tracking

**Library:** Project 05 – SQL Learnings & Reference Library  
**Workstream:** Recursive SQL and renewal-chain integrity  
**Database:** MySQL 8.0+  
**Practice environment:** SQLHammer

## 1. The business problem

A policy can renew from a previous policy. In the SQLHammer exercise, `PreviousPolicyID` is a self-referencing relationship: it stores the `PolicyID` of the policy that came immediately before it.

A recursive CTE can follow these relationships. But if the data contains a cycle, a traversal could revisit policies repeatedly. We can carry a record of the IDs already visited along the current path and use `FIND_IN_SET()` to reject a candidate that has already appeared.

## 2. Example data and branching

The original chain was:

| PolicyID | PreviousPolicyID | AnnualPremium |
|---:|---:|---:|
| 101 | NULL | 1,000.00 |
| 102 | 101 | 2,000.00 |
| 103 | 102 | 500.00 |
| 104 | 103 | 3,000.00 |
| 105 | 104 | 700.00 |
| 106 | 105 | 1,500.00 |

A further policy, 107, was inserted with `PreviousPolicyID = 102`. This creates a branch: policies 103 and 107 both follow policy 102.

## 3. What does FIND_IN_SET() do?

MySQL's `FIND_IN_SET(search_value, comma_separated_list)` searches for a value in a comma-separated string.

```sql
SELECT FIND_IN_SET('103', '101,102,103,104,105');
```

This returns `3`, because 103 is the third item.

```sql
SELECT FIND_IN_SET('106', '101,102,103,104,105');
```

This returns `0`, because 106 is not present.

A positive result is the position of the first match; zero means no match; NULL is returned if either argument is NULL.

## 4. Carrying a visited path

The recursive CTE carries a text column called `VisitedPath`. It starts with the anchor policy ID and grows as the CTE follows each relationship.

| PolicyID | VisitedPath |
|---:|---|
| 101 | 101 |
| 102 | 101,102 |
| 103 | 101,102,103 |
| 107 | 101,102,107 |

Each branch carries its own path. The branch through 103 does not inherit policy 107, and vice versa.

## 5. The cycle-prevention condition

```sql
WHERE FIND_IN_SET(
    CAST(p.PolicyID AS CHAR),
    pr.VisitedPath
) = 0
```

Read this as: **only accept the candidate policy if its ID is not already in the path visited so far.**

- `p.PolicyID` is the candidate next policy found by the recursive join.
- `CAST(... AS CHAR)` converts the numeric ID to text so it can be searched in the text path.
- `pr.VisitedPath` is the path carried by the current recursive result.
- `FIND_IN_SET()` returns zero when the candidate is absent.
- Therefore, `= 0` allows a candidate that has not yet appeared on this path.

The logic can feel backwards initially: when the value is absent, the function returns 0, so `0 = 0` is TRUE and the row is accepted. If the value is found at position 1, 2, 3, etc., the comparison is FALSE and the candidate is rejected.

## 6. Complete SQLHammer example

```sql
WITH RECURSIVE Policy_Renewals AS (
    -- ANCHOR: start at the original policy
    SELECT
        PolicyID,
        PreviousPolicyID,
        AnnualPremium,
        CAST(PolicyID AS CHAR(2000)) AS VisitedPath,
        0 AS RenewalLevel
    FROM policies
    WHERE PolicyID = 101
      AND PreviousPolicyID IS NULL

    UNION ALL

    -- RECURSIVE MEMBER: find the next policies
    SELECT
        p.PolicyID,
        p.PreviousPolicyID,
        p.AnnualPremium,
        CONCAT(pr.VisitedPath, ',', p.PolicyID),
        pr.RenewalLevel + 1
    FROM policies p
    INNER JOIN Policy_Renewals pr
        ON p.PreviousPolicyID = pr.PolicyID
    WHERE FIND_IN_SET(
        CAST(p.PolicyID AS CHAR),
        pr.VisitedPath
    ) = 0
)
SELECT
    PolicyID,
    PreviousPolicyID,
    AnnualPremium,
    RenewalLevel,
    VisitedPath
FROM Policy_Renewals;
```

### Anchor member

The anchor starts at policy 101, initializes the path to `101`, and sets `RenewalLevel` to zero.

### Recursive join

```sql
ON p.PreviousPolicyID = pr.PolicyID
```

Finds a policy whose predecessor is a policy already found by the CTE.

### Extend the path

```sql
CONCAT(pr.VisitedPath, ',', p.PolicyID)
```

Appends the newly accepted policy ID to the existing path.

### Increase the level

```sql
pr.RenewalLevel + 1
```

Increases the depth by one for each relationship step from the anchor.

## 7. A subtle but important execution detail

The WHERE condition checks the existing path in `pr.VisitedPath`. If the candidate is not already there, the row is accepted. The SELECT list then builds the new path with `CONCAT()`. That newly constructed path is carried into the next recursive pass.

In other words, the condition checks the path that existed before the candidate is appended. It does not check the CONCAT result being created in the same row.

## 8. Reading the result

With policy 107 added, the recursive query returns both branches:

| PolicyID | PreviousPolicyID | RenewalLevel | VisitedPath |
|---:|---:|---:|---|
| 101 | NULL | 0 | 101 |
| 102 | 101 | 1 | 101,102 |
| 103 | 102 | 2 | 101,102,103 |
| 107 | 102 | 2 | 101,102,107 |
| 104 | 103 | 3 | 101,102,103,104 |
| 105 | 104 | 4 | 101,102,103,104,105 |
| 106 | 105 | 5 | 101,102,103,104,105,106 |

The output order of sibling branches is not guaranteed without an explicit final `ORDER BY`. Both 103 and 107 are level 2 because each is two relationship steps from 101.

## 9. What happens when a candidate has already been visited?

Suppose a candidate ID is already in the path:

| Candidate PolicyID | Existing VisitedPath | FIND_IN_SET result | Accepted? |
|---:|---|---:|---|
| 106 | 101,102,103,104,105 | 0 | Yes |
| 103 | 101,102,103,104,105,106 | 3 | No |

In the second example, 103 is already the third item. The expression `3 = 0` is FALSE, so the candidate is rejected.

**Important limitation:** this protects a traversal path explored from the chosen anchor. A cycle in a disconnected component will not be found by a CTE anchored elsewhere. This is not a substitute for validating renewal relationships and enforcing appropriate business rules.

## 10. Design considerations

- This comma-separated path technique is convenient for integer IDs, where commas cannot occur inside the identifier.
- The path grows with each recursive step, so consider string length and performance for deep hierarchies.
- MySQL's recursion-depth limit is a separate safeguard, not a replacement for cycle detection.
- A self-referencing foreign key ensures that the predecessor ID exists. It does not, by itself, prevent every business-level cycle.
- `RenewalLevel` is calculated traversal depth, not a stored policy attribute or necessarily a calendar year.

## 11. Learning exercises

1. What does `FIND_IN_SET('103', '101,102,103,104')` return?
2. Why do we compare the result with zero?
3. Why is `p.PolicyID` converted to CHAR?
4. At what point is the candidate appended to `VisitedPath`?
5. Why do policies 103 and 107 have the same renewal level?
6. Would a cycle in a disconnected component be found by a CTE anchored at policy 101? Explain.

## Key takeaway

`FIND_IN_SET()` is not recursive by itself. It is a string-search function used as a control inside the recursive member's WHERE clause. The recursive CTE follows the policy relationships; the visited path and `FIND_IN_SET() = 0` condition help prevent the traversal from revisiting a policy already on that path.

---

*Learning note: This guide documents the SQLHammer practice exercise. Its table and column names are specific to that exercise and are not a replacement for the wider insurance portfolio data model.*
