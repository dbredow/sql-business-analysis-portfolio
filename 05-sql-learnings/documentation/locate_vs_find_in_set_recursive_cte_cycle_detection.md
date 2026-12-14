# Learning Guide: LOCATE() vs FIND_IN_SET() for Recursive CTE Path Tracking

**Library:** Project 05 – SQL Learnings & Reference Library  
**Related training:** Project 06 – Recursive SQL training  
**Workstream:** Recursive SQL, renewal lineage and cycle detection  
**Database:** MySQL 8.0+

## 1. The question

When a recursive CTE follows relationships such as policy renewals, how can it remember which records it has already visited?

Two useful MySQL string functions can help:

- `FIND_IN_SET()` searches for an exact item in a comma-separated list.
- `LOCATE()` searches for a substring within a string.

Both can be used as cycle guards when the path is deliberately formatted.

The functions are not recursive. The recursive CTE follows the relationships; the path column records the traversal history; the WHERE condition decides whether a candidate may be added.

## 2. The example renewal chain

Our Project 06 practice table is `training_policy`. Its relevant relationship is:

```text
training_policy.PolicyID
training_policy.PreviousPolicyID
```

A row's `PreviousPolicyID` identifies the policy immediately before it. For example:

| PolicyID | PreviousPolicyID |
|---:|---:|
| 100 | NULL |
| 101 | 100 |
| 102 | 101 |
| 103 | 102 |

The traversal join is:

```sql
ON P.PreviousPolicyID = PRC.PolicyID
```

Read this as: find the next policy whose previous-policy reference matches the policy in the current recursive result.

## 3. Method A – comma-separated path with FIND_IN_SET()

### Build the path

The anchor initializes the path with the starting policy ID:

```sql
CAST(PolicyID AS CHAR(2000)) AS VisitedPath
```

For policy 100, the path is:

```text
100
```

The recursive member appends the candidate policy:

```sql
CONCAT(PRC.VisitedPath, ',', P.PolicyID)
```

The path grows like this:

| PolicyID reached | VisitedPath |
|---:|---|
| 100 | 100 |
| 101 | 100,101 |
| 102 | 100,101,102 |
| 103 | 100,101,102,103 |

### Test whether the candidate has already appeared

```sql
WHERE FIND_IN_SET(
    CAST(P.PolicyID AS CHAR),
    PRC.VisitedPath
) = 0
```

`FIND_IN_SET(search_value, comma_separated_list)` returns:

- A positive integer: the position of the exact item in the list.
- `0`: the item is not present.
- `NULL`: either argument is NULL.

Therefore, `= 0` accepts a candidate that has not yet appeared in the current path.

Example:

| Candidate | VisitedPath | FIND_IN_SET result | Accepted by `= 0`? |
|---:|---|---:|---|
| 100 | 100,101,102 | 1 | No |
| 101 | 100,101,102 | 2 | No |
| 102 | 100,101,102 | 3 | No |
| 103 | 100,101,102 | 0 | Yes |

The function returns the position, not simply TRUE or FALSE. The WHERE condition turns that result into the allow/reject decision.

## 4. Method B – slash-delimited path with LOCATE()

### Build the path

The anchor starts with delimiters around the ID:

```sql
CAST(CONCAT('/', PolicyID, '/') AS CHAR(2000)) AS PolicyPath
```

For policy 100:

```text
/100/
```

The recursive member appends the next ID and a trailing slash:

```sql
CONCAT(
    PRC.PolicyPath,
    P.PolicyID,
    '/'
)
```

The path grows like this:

| PolicyID reached | PolicyPath |
|---:|---|
| 100 | /100/ |
| 101 | /100/101/ |
| 102 | /100/101/102/ |
| 103 | /100/101/102/103/ |

### Test whether the candidate has already appeared

```sql
WHERE LOCATE(
    CONCAT('/', P.PolicyID, '/'),
    PRC.PolicyPath
) = 0
```

`LOCATE(substring, string)` returns:

- A positive integer: the starting position of the substring.
- `0`: the substring is not present.
- `NULL`: if an argument is NULL.

The slash on both sides of the candidate is important. It makes the search token-specific, rather than searching for an ID as an arbitrary substring.

For example, searching for `/10/` will not match `/100/` or `/1001/`.

## 5. Why the delimiters matter

A naive substring search can produce false matches:

| Path | Search for `10` | Problem |
|---|---|---|
| 100,101 | Found | Could be mistaken for policy 10 |
| /100/101/ | Search for /10/ | Not found |

With the slash-delimited method, the candidate is wrapped in the same delimiter used in the path:

```sql
CONCAT('/', P.PolicyID, '/')
```

This is what makes the `LOCATE()` test behave like an exact token check for integer IDs.

The comma-separated `FIND_IN_SET()` method already treats commas as item boundaries, so it does not need the same extra wrapping.

## 6. Complete query – FIND_IN_SET() version

This version starts at all original policies and returns the original policy ID, current policy ID, previous policy ID, renewal level and visited path.

```sql
WITH RECURSIVE PolicyRenewalChain AS
(
    -- ANCHOR MEMBER
    SELECT
        PolicyID,
        PreviousPolicyID,
        PolicyID AS OriginalPolicyID,
        0 AS RenewalLevel,
        CAST(PolicyID AS CHAR(2000)) AS VisitedPath
    FROM training_policy
    WHERE PreviousPolicyID IS NULL

    UNION ALL

    -- RECURSIVE MEMBER
    SELECT
        P.PolicyID,
        P.PreviousPolicyID,
        PRC.OriginalPolicyID,
        PRC.RenewalLevel + 1,
        CONCAT(PRC.VisitedPath, ',', P.PolicyID)
    FROM training_policy P
    INNER JOIN PolicyRenewalChain PRC
        ON P.PreviousPolicyID = PRC.PolicyID
    WHERE FIND_IN_SET(
        CAST(P.PolicyID AS CHAR),
        PRC.VisitedPath
    ) = 0
)
SELECT
    PolicyID,
    PreviousPolicyID,
    OriginalPolicyID,
    RenewalLevel,
    VisitedPath
FROM PolicyRenewalChain
ORDER BY OriginalPolicyID, RenewalLevel, PolicyID;
```

## 7. Complete query – LOCATE() version

The relationship and output are the same. Only the path representation and cycle-check expression change.

```sql
WITH RECURSIVE PolicyRenewalChain AS
(
    -- ANCHOR MEMBER
    SELECT
        PolicyID,
        PreviousPolicyID,
        PolicyID AS OriginalPolicyID,
        0 AS RenewalLevel,
        CAST(CONCAT('/', PolicyID, '/') AS CHAR(2000)) AS PolicyPath
    FROM training_policy
    WHERE PreviousPolicyID IS NULL

    UNION ALL

    -- RECURSIVE MEMBER
    SELECT
        P.PolicyID,
        P.PreviousPolicyID,
        PRC.OriginalPolicyID,
        PRC.RenewalLevel + 1,
        CONCAT(PRC.PolicyPath, P.PolicyID, '/')
    FROM training_policy P
    INNER JOIN PolicyRenewalChain PRC
        ON P.PreviousPolicyID = PRC.PolicyID
    WHERE LOCATE(
        CONCAT('/', P.PolicyID, '/'),
        PRC.PolicyPath
    ) = 0
)
SELECT
    PolicyID,
    PreviousPolicyID,
    OriginalPolicyID,
    RenewalLevel,
    PolicyPath
FROM PolicyRenewalChain
ORDER BY OriginalPolicyID, RenewalLevel, PolicyID;
```

## 8. The key recursive idea – carry versus change

The recursive member carries forward some values unchanged and calculates others:

| Expression | Behaviour | Reason |
|---|---|---|
| `PRC.OriginalPolicyID` | Carries forward | Every policy in the chain retains the same root policy |
| `PRC.RenewalLevel + 1` | Changes | Each relationship step increases the depth |
| `CONCAT(PRC.VisitedPath, ',', P.PolicyID)` | Extends | Adds the newly accepted policy to the path |
| `P.PolicyID` | New current value | Identifies the candidate policy found in this iteration |

This is a useful mental model: a recursive CTE can preserve lineage, calculate new values and extend a path at the same time.

## 9. Column order in the anchor and recursive member

The anchor and recursive SELECT statements must return the same number of columns, in the same positional order, with compatible data types.

For example, if the anchor returns:

1. `PolicyID`
2. `OriginalPolicyID`
3. `PreviousPolicyID`
4. `RenewalLevel`

then the recursive member must return the corresponding values in exactly those positions.

The recursive member's aliases do not rearrange the columns. The CTE column names are established by the anchor (or by an explicit CTE column list), and the recursive values are matched by position.

A mismatch can silently put values into the wrong logical columns when their types are compatible, or cause a type/conversion error when they are not.

## 10. Which method should I use?

| Consideration | FIND_IN_SET() | LOCATE() |
|---|---|---|
| Path format | `100,101,102` | `/100/101/102/` |
| Search | Exact comma-separated item | Substring search with explicit token delimiters |
| Result when found | Position in list | Character position |
| Result when absent | 0 | 0 |
| Delimiter handling | Built into function | Must be designed carefully |
| Readability | Natural for a list of IDs | Natural for a visible path |
| Main caution | Comma-separated string must remain well formed | Delimiters must wrap the complete token |

**Practical guidance:** choose `FIND_IN_SET()` when the path is simply a comma-separated list of IDs. Choose `LOCATE()` when a delimiter-wrapped path is also useful as a readable lineage string. Neither is universally faster or automatically safer; test performance and edge cases with realistic data.

## 11. Cycle detection – what the guard does and does not do

Suppose the traversal path is `100,101,102` and the next candidate is 100.

- `FIND_IN_SET('100', '100,101,102')` returns 1.
- The condition `1 = 0` is FALSE.
- The candidate is rejected, so it is not added to the next recursive result.

For the LOCATE version:

- `LOCATE('/100/', '/100/101/102/')` returns 1.
- The condition `1 = 0` is FALSE.
- The candidate is rejected.

**Important scope limitation:** a path guard protects the traversal paths that the CTE actually explores. If a query anchors only at rows where `PreviousPolicyID IS NULL`, a disconnected circular component has no root and will not be reached from those anchors. To investigate a suspected cycle, anchor deliberately at a member of that component or run a separate data-quality check.

The path guard is a traversal safeguard, not a complete integrity-control strategy. Also validate missing references, unexpected duplicate relationships and business rules. MySQL's recursion-depth limit is a separate safety limit, not a replacement for cycle detection.

## 12. CAST and recursive column width

The anchor establishes the recursive CTE column's type and width. A path that starts as a numeric ID must be made into a sufficiently wide character value before recursive concatenation.

Examples:

```sql
CAST(PolicyID AS CHAR(2000)) AS VisitedPath
```

and:

```sql
CAST(CONCAT('/', PolicyID, '/') AS CHAR(2000)) AS PolicyPath
```

The chosen width should be sufficient for the expected maximum path. It is not a magic value: consider the maximum ID length, delimiters and maximum depth. Very deep paths also have performance and memory implications.

## 13. Practice questions

1. What does `FIND_IN_SET('102', '100,101,102')` return, and why?
2. What does `LOCATE('/102/', '/100/101/102/')` return?
3. Why would `LOCATE('10', '/100/101/')` be an unsafe cycle check?
4. Why do we use `PRC.OriginalPolicyID` in the recursive member?
5. Why must the anchor and recursive member return columns in the same order?
6. What happens if a cycle is disconnected from all anchor rows?
7. Which method would you choose if you also want to display the path to a user, and why?

## Key takeaway

Both techniques record the path already traversed and reject a candidate that is already on that path. `FIND_IN_SET()` searches an exact comma-separated item; `LOCATE()` searches for a delimiter-wrapped token in a string. The recursive join drives traversal, the path carries history, and the WHERE condition prevents revisiting an ID on the current path.

---

*Learning note: This guide compares two MySQL techniques used in the Project 06 recursive-training exercises and extends the earlier Project 05 FIND_IN_SET() reference.*
