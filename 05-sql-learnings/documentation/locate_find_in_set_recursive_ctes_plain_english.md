# Understanding LOCATE() and FIND_IN_SET() in Recursive CTEs
## A plain-English walkthrough using insurance policy renewals

**Project:** 05 – SQL Learnings  
**Related practical training:** Project 06 – Recursive SQL  
**Database:** MySQL 8.0+  
**Topic:** Remembering which policies have already been visited, and preventing a recursive query from going around in circles.

---

## 1. Why are we learning this?

Imagine an insurance policy renews every year.

- Policy 100 is the original policy.
- Policy 101 renews policy 100.
- Policy 102 renews policy 101.
- Policy 103 renews policy 102.

We can draw the relationship like this:

```text
100 → 101 → 102 → 103
```

Our table stores this relationship using two columns:

| PolicyID | PreviousPolicyID | Plain-English meaning |
|---:|---:|---|
| 100 | NULL | This is the original policy; it has no predecessor |
| 101 | 100 | Policy 101 follows policy 100 |
| 102 | 101 | Policy 102 follows policy 101 |
| 103 | 102 | Policy 103 follows policy 102 |

The recursive CTE follows the links from one policy to the next.

The join that makes this happen is:

```sql
ON P.PreviousPolicyID = PRC.PolicyID
```

Read it in everyday language:

> Find a policy in the main table whose PreviousPolicyID is the same as the PolicyID we have already reached.

If the current policy is 100, this finds policy 101. When the current policy becomes 101, it finds policy 102, and so on.

That is the travelling part of the query.

But there is another problem we need to think about.

## 2. What if the data contains a circle?

Data is not always perfect. Someone might accidentally enter a relationship that points back to an earlier policy.

For example:

```text
100 → 101 → 102
↑           |
└───────────┘
```

In table form, the problem could look like this:

| PolicyID | PreviousPolicyID |
|---:|---:|
| 100 | 102 |
| 101 | 100 |
| 102 | 101 |

The records now form a loop:

1. Start at 100.
2. Follow to 101.
3. Follow to 102.
4. Follow back to 100.
5. Follow to 101 again.
6. Follow to 102 again.

The query could keep going around this loop until MySQL's recursion limit stops it.

We need a way for the query to remember where it has already been.

Think of walking through a maze and leaving a trail of breadcrumbs. Every time you reach a new room, you add its number to your list. Before entering another room, you check whether you have already visited it.

That is exactly what our path column does.

**Important:** the path is a record of the journey taken by one recursive branch. It is not a permanent database table and it does not change the source policy records.

---

## 3. Two ways to keep our list of visited policies

MySQL gives us useful string functions that can help.

We will compare:

1. `FIND_IN_SET()` – searches for an exact item in a comma-separated list.
2. `LOCATE()` – searches for a piece of text inside another piece of text. We make it safe for policy IDs by using separators.

Both approaches can help us answer:

> Have we already visited this policy on the current journey?

They use different formats, but the overall idea is the same.

---

# Part A – FIND_IN_SET()

## 4. What does FIND_IN_SET() do?

Imagine you have written down the policy IDs you have visited:

```text
100,101,102
```

You now want to know whether policy 101 is already on your list.

You could look through the list yourself. SQL can do that for you:

```sql
FIND_IN_SET('101', '100,101,102')
```

The answer is:

```text
2
```

Why 2? Because 101 is the second item in the list.

The function returns the item's position, not just a yes or no answer.

| Search for | List | Result | Explanation |
|---|---|---:|---|
| 100 | 100,101,102 | 1 | It is the first item |
| 101 | 100,101,102 | 2 | It is the second item |
| 102 | 100,101,102 | 3 | It is the third item |
| 103 | 100,101,102 | 0 | It is not in the list |

There is one more possible result:

- If either argument is NULL, the function returns NULL.

## 5. How do we build the comma-separated list?

A recursive CTE has an anchor member and a recursive member.

The anchor is where the journey starts.

For our original policy, the first visited ID is simply its own PolicyID:

```sql
CAST(PolicyID AS CHAR(2000)) AS VisitedPath
```

For policy 100, this creates:

```text
100
```

Why use CAST?

The PolicyID column is a number. Our path needs to become text because we are going to join several IDs together into one string.

The CAST tells MySQL:

> Treat this value as text, and reserve enough character width for the path to grow.

The recursive member then adds the next policy ID to the end of the path:

```sql
CONCAT(PRC.VisitedPath, ',', P.PolicyID)
```

Read this in plain English:

- Take the path we already have.
- Add a comma.
- Add the new policy ID.

The path grows like this:

| Stage | Current policy | VisitedPath |
|---|---:|---|
| Starting point | 100 | 100 |
| First renewal | 101 | 100,101 |
| Second renewal | 102 | 100,101,102 |
| Third renewal | 103 | 100,101,102,103 |

We have now built a running record of the journey.

## 6. How does FIND_IN_SET() stop a loop?

Here is the important condition:

```sql
WHERE FIND_IN_SET(
    CAST(P.PolicyID AS CHAR),
    PRC.VisitedPath
) = 0
```

Let's translate it:

- Take the policy ID we are thinking of visiting next.
- Look for it in the list of policies we have already visited.
- If the result is zero, it is not on the list, so allow it.
- If the result is 1, 2, 3 or another positive number, it is already on the list, so reject it.

For example, the current path is:

```text
100,101,102
```

The next candidate is policy 100.

```sql
FIND_IN_SET('100', '100,101,102')
```

The result is 1.

Our WHERE condition then tests:

```sql
1 = 0
```

That is false, so policy 100 is not added again.

The function finds the repeat; the WHERE clause decides to reject it.

### A small but important distinction

`FIND_IN_SET()` does not stop the entire query by itself. It returns a number. The WHERE condition uses that number to decide whether the candidate row is allowed into the next recursive result.

---

# Part B – LOCATE()

## 7. What does LOCATE() do?

`LOCATE()` searches for one piece of text inside another.

For example:

```sql
LOCATE('101', '100,101,102')
```

It returns 5 because the characters '101' begin at position 5.

If the text is not found, it returns 0. If an argument is NULL, the result is NULL.

This sounds simple, but there is a trap when our values are numbers stored inside a longer string.

## 8. Why searching for an ID without separators can be dangerous

Imagine we have these policy IDs:

- 10
- 100
- 1001

If we search for the text '10' inside a path containing '100', SQL will find those two characters at the beginning of 100.

For example:

```sql
LOCATE('10', '100,101,102')
```

This returns a positive position, even though policy 10 is not actually in the list as a separate policy.

That is a false match.

A false match is when SQL thinks it has found the value we want, but it has only found the same characters inside a different value.

We can avoid this by putting separators around every ID.

## 9. Build a slash-delimited path

Instead of:

```text
100,101,102
```

we use:

```text
/100/101/102/
```

The anchor starts the path like this:

```sql
CAST(CONCAT('/', PolicyID, '/') AS CHAR(2000)) AS PolicyPath
```

For policy 100, the result is:

```text
/100/
```

The recursive member adds the next policy:

```sql
CONCAT(
    PRC.PolicyPath,
    P.PolicyID,
    '/'
)
```

The path then develops:

| Stage | Current policy | PolicyPath |
|---|---:|---|
| Starting point | 100 | /100/ |
| First renewal | 101 | /100/101/ |
| Second renewal | 102 | /100/101/102/ |
| Third renewal | 103 | /100/101/102/103/ |

The slashes mark the beginning and end of each ID.

## 10. How does LOCATE() stop a loop?

We use:

```sql
WHERE LOCATE(
    CONCAT('/', P.PolicyID, '/'),
    PRC.PolicyPath
) = 0
```

Let's translate it:

1. Take the candidate policy ID.
2. Put a slash before it and a slash after it.
3. Search for that complete token in the existing path.
4. If LOCATE returns zero, the token is not present, so allow it.
5. If LOCATE returns a positive number, it is already present, so reject it.

Suppose our existing path is:

```text
/100/101/102/
```

We are considering policy 100.

The search becomes:

```sql
LOCATE('/100/', '/100/101/102/')
```

It returns 1 because the exact token starts at the first character.

The WHERE condition tests whether 1 = 0. It does not, so the row is rejected.

Now compare policy 10:

```sql
LOCATE('/10/', '/100/101/102/')
```

This returns 0. There is no complete `/10/` token in the path. The characters '10' inside '/100/' do not count as a match.

That is why the separators matter.

---

# Part C – Compare the two methods

## 11. Side-by-side comparison

| Question | FIND_IN_SET() | LOCATE() |
|---|---|---|
| What does it search? | An exact item in a comma-separated list | A substring inside a string |
| Example path | 100,101,102 | /100/101/102/ |
| How is the candidate searched? | As an item | Wrapped in slashes |
| What does a positive result mean? | The item's position in the list | The character position where the search starts |
| What does zero mean? | Item not found | Substring not found |
| What happens with NULL? | Returns NULL if an argument is NULL | Returns NULL if an argument is NULL |
| Main thing to remember | Commas separate the items | Delimiters must mark complete IDs |

Neither is automatically the best method in every situation.

Use `FIND_IN_SET()` when you have a comma-separated list and want to test for an exact item.

Use `LOCATE()` when you have a string path and deliberately wrap each ID in separators.

For our policy IDs, both can work well when the path is built consistently.

## 12. A practical note about the path

The path is not the relationship itself.

The relationship is held in the table:

```sql
P.PreviousPolicyID = PRC.PolicyID
```

The path is just the record of where the current recursive journey has been.

Think of it this way:

- The join tells us where to go next.
- The path tells us where we have already been.
- The WHERE condition checks whether the next step would take us somewhere we have already visited.

These are three different jobs.

---

# Part D – Put the pieces together

## 13. Complete example using FIND_IN_SET()

This query follows the renewal chain and keeps track of the original policy, the renewal level and the visited path.

```sql
WITH RECURSIVE PolicyRenewalChain AS
(
    -- 1. ANCHOR: find the original policies
    SELECT
        PolicyID,
        PreviousPolicyID,
        PolicyID AS OriginalPolicyID,
        0 AS RenewalLevel,
        CAST(PolicyID AS CHAR(2000)) AS VisitedPath

    FROM training_policy

    WHERE PreviousPolicyID IS NULL

    UNION ALL

    -- 2. RECURSIVE MEMBER: find the next policies
    SELECT
        P.PolicyID,
        P.PreviousPolicyID,
        PRC.OriginalPolicyID,
        PRC.RenewalLevel + 1,
        CONCAT(PRC.VisitedPath, ',', P.PolicyID)

    FROM training_policy P

    INNER JOIN PolicyRenewalChain PRC
        ON P.PreviousPolicyID = PRC.PolicyID

    -- 3. CYCLE GUARD: do not visit an ID twice on this path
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

ORDER BY
    OriginalPolicyID,
    RenewalLevel;
```

## 14. Complete example using LOCATE()

The logic is the same. We have only changed the way the path is written and checked.

```sql
WITH RECURSIVE PolicyRenewalChain AS
(
    -- 1. ANCHOR: find the original policies
    SELECT
        PolicyID,
        PreviousPolicyID,
        PolicyID AS OriginalPolicyID,
        0 AS RenewalLevel,
        CAST(CONCAT('/', PolicyID, '/') AS CHAR(2000)) AS PolicyPath

    FROM training_policy

    WHERE PreviousPolicyID IS NULL

    UNION ALL

    -- 2. RECURSIVE MEMBER: find the next policies
    SELECT
        P.PolicyID,
        P.PreviousPolicyID,
        PRC.OriginalPolicyID,
        PRC.RenewalLevel + 1,
        CONCAT(PRC.PolicyPath, P.PolicyID, '/')

    FROM training_policy P

    INNER JOIN PolicyRenewalChain PRC
        ON P.PreviousPolicyID = PRC.PolicyID

    -- 3. CYCLE GUARD: do not visit an ID twice on this path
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

ORDER BY
    OriginalPolicyID,
    RenewalLevel;
```

## 15. How to read the recursive member

There are four especially important expressions in these examples:

| Expression | Plain-English explanation |
|---|---|
| `P.PolicyID` | The new policy we have just found |
| `PRC.OriginalPolicyID` | Keep the identity of the policy where this chain began |
| `PRC.RenewalLevel + 1` | Increase the renewal count by one |
| `CONCAT(PRC.VisitedPath, ',', P.PolicyID)` | Add the new policy to the list of visited policies |

Notice that some values are carried forward unchanged and others are changed or extended.

This is a very useful way to think about recursive SQL.

---

# Part E – Two important lessons we discovered

## 16. Column order matters

The anchor and recursive member must return the same number of columns, in the same order.

MySQL matches the values by their position, not by the alias written in the recursive SELECT.

For example, the anchor might return:

1. PolicyID
2. OriginalPolicyID
3. PreviousPolicyID
4. RenewalLevel

The recursive member must return the corresponding values in exactly those positions.

If the second and third values are swapped, SQL will still try to place the second recursive value into the second CTE column. It does not rearrange them because the aliases look familiar.

This can produce incorrect results or a data-type error.

The anchor establishes the CTE column names (unless a column list is supplied after the CTE name). The recursive member supplies the next set of values by position.

## 17. Why do we use PRC.OriginalPolicyID?

At the start of a chain, the original policy is the current policy.

For policy 100:

```sql
PolicyID AS OriginalPolicyID
```

This gives us 100.

When we move to policy 101, we do not want to replace the original policy with 101. We want to remember that 101 belongs to the chain that began at 100.

So the recursive member uses:

```sql
PRC.OriginalPolicyID
```

This means:

> Take the original policy ID from the previous recursive result and keep it unchanged.

By contrast:

```sql
PRC.RenewalLevel + 1
```

means:

> Take the previous renewal level and increase it by one.

One expression preserves a value; the other changes a value.

---

# Part F – Important limitations and checks

## 18. A cycle guard does not find every possible problem

There is an important limitation.

Our example starts at policies where:

```sql
PreviousPolicyID IS NULL
```

This means it starts only at original policies.

If a separate group of policies forms a circle and none of them has a NULL PreviousPolicyID, the query will not start inside that group. It will not reach the circular records from the normal anchor.

So the cycle guard protects a path that the query is following. It does not automatically find every disconnected circular relationship in the table.

For a suspected disconnected cycle, we would need a separate diagnostic query or deliberately start a traversal from a member of that group.

Also remember:

- A missing previous-policy reference is a data-quality issue.
- A circular relationship is a different data-quality issue.
- A policy with two or more successor records may be a valid branch or may need investigation, depending on the business rules.
- MySQL's recursion-depth limit is a safety limit, not a substitute for cycle detection.

## 19. CAST and path width

The anchor defines the type and width of the recursive path column.

If the path is too short, it may not have enough room to store all the IDs as the chain grows.

For that reason, we cast the anchor path to a sufficiently wide character type:

```sql
CAST(PolicyID AS CHAR(2000))
```

or:

```sql
CAST(CONCAT('/', PolicyID, '/') AS CHAR(2000))
```

The value 2000 is an example chosen for our practice data. It should not be copied blindly into every production query. The width should be based on the expected maximum number of IDs, their lengths and the separators.

Long paths can also use more memory and processing time.

---

# Part G – Practice questions

Try answering these before looking back at the examples.

1. What does `FIND_IN_SET('102', '100,101,102')` return? Explain why.
2. What does `FIND_IN_SET('103', '100,101,102')` return?
3. What does `LOCATE('/102/', '/100/101/102/')` return?
4. Why is `LOCATE('10', '/100/101/')` not a safe way to check whether policy 10 has been visited?
5. Why do we add slashes around the policy ID in the LOCATE version?
6. What is the job of `PRC.OriginalPolicyID`?
7. What is the difference between `PRC.OriginalPolicyID` and `PRC.RenewalLevel + 1`?
8. What does the join do, and what does the path do?
9. Why must the anchor and recursive member return their columns in the same order?
10. Can a cycle guard stop a disconnected circular group if the recursive query never reaches it from its anchor? Explain.

## Suggested practical experiment

Use a copy of the training table so that the normal exercise data remains unchanged.

Create a deliberate circular relationship in the copy, then compare:

- What happens without a cycle guard?
- What happens with the `FIND_IN_SET()` guard?
- What happens with the `LOCATE()` guard?
- What happens when the cycle is disconnected from the original-policy anchors?

Do this in a controlled test and use a modest recursion depth. Do not introduce circular references into the main Binder Triangles project data.

---

## Final takeaway

A recursive CTE is like following a chain of connected records.

The join tells SQL which record comes next. The path records the route taken so far. The cycle check asks whether the next record is already on that route.

- `FIND_IN_SET()` checks an exact item in a comma-separated list.
- `LOCATE()` searches for a delimiter-wrapped item in a string.
- `CAST()` gives the path a suitable character type and width.
- `PRC.OriginalPolicyID` remembers where the journey began.
- `PRC.RenewalLevel + 1` counts how many steps have been taken.

The goal is not just to memorise the syntax. It is to understand what each piece is doing and why it is there.

*This guide records the Project 06 learning discussion in plain-English terms for reuse in Project 05's SQL reference library.*
