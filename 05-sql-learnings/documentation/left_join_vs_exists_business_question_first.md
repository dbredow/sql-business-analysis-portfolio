# LEFT JOIN vs EXISTS — Asking the Business Question First

## Purpose

This guide compares `LEFT JOIN`, `INNER JOIN`, `EXISTS` and `NOT EXISTS` using an insurance policy and claims example.

The central lesson is that these techniques can produce similar results, but they express different intentions:

- A JOIN brings related data together.
- EXISTS tests whether a qualifying related row exists.
- A LEFT JOIN preserves every row from the left-hand table, including rows with no match.
- Aggregating the many-side before joining can protect the grain of the result and prevent measures being duplicated.

The best starting point is not "Which SQL construct should I use?" It is:

> What is the business question, and what should one row in the output represent?

## 1. Start with the business questions

For a policy and claims report, ask these questions in order:

1. **Does a claim exist against this policy?**
2. If yes, **how many claims are there?**
3. **How much are the claims worth?**
4. Do we want every policy in the report, or only policies that meet a claim condition?

These are separate requirements. The existence of a claim, its status, its count and its financial value are not interchangeable.

### Claim status versus claim existence

The `ClaimStatus` field describes a claim row that exists. It can tell us whether that claim is Open or Closed.

It cannot, by itself, tell us whether a policy has any claim rows. A policy with no claims has no related `ClaimStatus` value to inspect.

That is why we need a relationship test such as EXISTS, or a join that exposes whether a matching claim was found.

## 2. The relationship and the grain

The relationship is one policy to zero, one or many claims:

- `policy`: one row per policy.
- `claim`: one row per claim.
- A policy can therefore match several claim rows.

This matters because joining a policy directly to its claims can multiply the policy row.

For example, if Policy 4001 has three open claims, a direct join returns three rows for Policy 4001. If we then sum a policy-level premium, that premium may be counted three times.

This is not a flaw in JOIN. It is a consequence of the one-to-many relationship and the resulting output grain.

## 3. LEFT JOIN — show the whole policy picture

Use LEFT JOIN when the report should retain every policy, including policies with no claims.

```sql
SELECT
    p.PolicyID,
    p.PolicyReference,
    p.PolicyStatus,
    c.ClaimID,
    c.ClaimStatus,
    c.IncurredAmount
FROM policy p
LEFT JOIN claim c
    ON p.PolicyID = c.PolicyID
ORDER BY p.PolicyID, c.ClaimID;
```

What happens?

- Every policy is retained.
- Matching claim rows are attached.
- A policy with no claims has NULL in the claim columns.
- A policy with several claims appears on several rows.

### Find policies with no claims at all

```sql
SELECT
    p.PolicyID,
    p.PolicyReference
FROM policy p
LEFT JOIN claim c
    ON p.PolicyID = c.PolicyID
WHERE c.ClaimID IS NULL;
```

The claim primary key is NULL when no matching claim was found.

### Important: condition placement changes the result

This query:

```sql
SELECT
    p.PolicyID,
    p.PolicyStatus,
    c.ClaimID,
    c.ClaimStatus
FROM policy p
LEFT JOIN claim c
    ON p.PolicyID = c.PolicyID
WHERE p.PolicyStatus = 'Active'
  AND c.ClaimStatus = 'Open';
```

filters out unmatched rows because their `ClaimStatus` is NULL. For this requirement, the LEFT JOIN behaves like an INNER JOIN: only active policies with matching open claims remain.

If the requirement is to retain every active policy but attach only its open claims, put the claim-status condition in the ON clause:

```sql
SELECT
    p.PolicyID,
    p.PolicyStatus,
    c.ClaimID,
    c.ClaimStatus
FROM policy p
LEFT JOIN claim c
    ON p.PolicyID = c.PolicyID
   AND c.ClaimStatus = 'Open'
WHERE p.PolicyStatus = 'Active';
```

Now active policies with no open claims remain, with NULL claim columns.

## 4. EXISTS — test whether a qualifying claim exists

Use EXISTS when the business question is a yes/no test and we do not need to return individual claim rows.

Requirement: find active policies that have at least one open claim.

```sql
SELECT
    p.PolicyID,
    p.PolicyReference,
    p.PolicyStatus
FROM policy p
WHERE p.PolicyStatus = 'Active'
  AND EXISTS
  (
      SELECT 1
      FROM claim c
      WHERE c.PolicyID = p.PolicyID
        AND c.ClaimStatus = 'Open'
  );
```

Read it in plain English:

"For each policy being considered, does a related claim exist where the claim status is Open?"

The inner query refers to `p.PolicyID` from the outer query. This is a **correlated subquery**.

EXISTS returns a TRUE/FALSE result to the outer query. It does not return the claim rows. A policy is returned once even if it has several matching open claims.

`SELECT 1` is conventional because EXISTS only tests whether a row is found; the selected value is not used.

## 5. LEFT JOIN and EXISTS can answer the same question

For the requirement "find active policies with at least one open claim", these two patterns can return the same set of policies:

### INNER JOIN pattern

```sql
SELECT
    p.PolicyID,
    p.PolicyStatus
FROM policy p
INNER JOIN claim c
    ON p.PolicyID = c.PolicyID
WHERE p.PolicyStatus = 'Active'
  AND c.ClaimStatus = 'Open';
```

### EXISTS pattern

```sql
SELECT
    p.PolicyID,
    p.PolicyStatus
FROM policy p
WHERE p.PolicyStatus = 'Active'
  AND EXISTS
  (
      SELECT 1
      FROM claim c
      WHERE c.PolicyID = p.PolicyID
        AND c.ClaimStatus = 'Open'
  );
```

The important difference is the output behaviour:

| Question | JOIN | EXISTS |
|---|---|---|
| Does a matching open claim exist? | Yes, by matching rows | Yes, directly tests existence |
| Returns claim columns if selected? | Yes | No |
| Can return a policy more than once? | Yes, once per matching claim | No, the outer policy row is not multiplied |
| Best fit when only existence matters? | Possible, but may create duplicates | Often the clearest expression |

A JOIN is not inherently inefficient or wrong. MySQL can optimise both patterns. Choose based on the result required, then inspect execution plans and indexes if performance matters.

## 6. When the report needs the whole picture: aggregate first, then LEFT JOIN

Requirement: show every policy, including those without claims, with the number of claims and total incurred amount.

Aggregate the many-side to one row per policy before joining:

```sql
WITH Policy_Claims AS
(
    SELECT
        PolicyID,
        COUNT(*) AS NumberOfClaims,
        SUM(IncurredAmount) AS TotalIncurred
    FROM claim
    GROUP BY PolicyID
)
SELECT
    p.PolicyID,
    p.PolicyReference,
    p.PolicyStatus,
    COALESCE(pc.NumberOfClaims, 0) AS NumberOfClaims,
    COALESCE(pc.TotalIncurred, 0) AS TotalIncurred,
    CASE
        WHEN pc.PolicyID IS NULL THEN 'No Claims'
        ELSE 'Has Claims'
    END AS ClaimsIndicator
FROM policy p
LEFT JOIN Policy_Claims pc
    ON p.PolicyID = pc.PolicyID
ORDER BY p.PolicyID;
```

The CTE produces one row per policy that has claims. The LEFT JOIN then preserves all policies. Because the CTE is already at policy grain, the final result remains one row per policy.

This is a useful pattern when a report needs counts and financial measures without multiplying policy-level values.

## 7. Two ways to report active policies with open-claim counts and amounts

Requirement: show active policies that have at least one open claim, with the number and total incurred amount of their open claims.

### Approach A — EXISTS for qualification, separate CTE for the measures

This is useful when the qualification test and the measures are genuinely different. For example, qualify a policy because it has an open claim, but display the count and incurred amount for **all** its claims.

```sql
WITH All_Policy_Claims AS
(
    SELECT
        PolicyID,
        COUNT(*) AS AllClaimCount,
        SUM(IncurredAmount) AS AllClaimsIncurred
    FROM claim
    GROUP BY PolicyID
)
SELECT
    p.PolicyID,
    p.PolicyReference,
    pc.AllClaimCount,
    pc.AllClaimsIncurred
FROM policy p
LEFT JOIN All_Policy_Claims pc
    ON p.PolicyID = pc.PolicyID
WHERE p.PolicyStatus = 'Active'
  AND EXISTS
  (
      SELECT 1
      FROM claim c
      WHERE c.PolicyID = p.PolicyID
        AND c.ClaimStatus = 'Open'
  );
```

Here EXISTS answers the qualification question (at least one open claim), while the CTE supplies measures across all claims. The two conditions are intentionally different.

If the CTE also aggregated only open claims and was inner-joined to the policy, the EXISTS check would repeat work unnecessarily.

### Approach B — aggregate open claims, then INNER JOIN

For the original requirement, where both qualification and measures concern open claims, this is usually the cleaner structure:

```sql
WITH Open_Claims AS
(
    SELECT
        PolicyID,
        COUNT(*) AS OpenClaimCount,
        SUM(IncurredAmount) AS OpenClaimsIncurred
    FROM claim
    WHERE ClaimStatus = 'Open'
    GROUP BY PolicyID
)
SELECT
    p.PolicyID,
    p.PolicyReference,
    oc.OpenClaimCount,
    oc.OpenClaimsIncurred
FROM policy p
INNER JOIN Open_Claims oc
    ON p.PolicyID = oc.PolicyID
WHERE p.PolicyStatus = 'Active';
```

The CTE contains only policies with open claims. The INNER JOIN therefore both qualifies the policies and brings in the required measures. A separate EXISTS check is unnecessary.

### Which approach should we choose?

| Business requirement | Suitable pattern |
|---|---|
| Does at least one qualifying claim exist? | EXISTS |
| Return every policy, whether or not it has claims | LEFT JOIN |
| Find policies with no claims | LEFT JOIN + IS NULL, or NOT EXISTS |
| Show every policy with claim counts and totals | Aggregate CTE + LEFT JOIN |
| Show only active policies with open-claim counts and totals | Open-claims aggregate CTE + INNER JOIN |
| Qualify by open claims, but show measures for all claims | EXISTS + all-claims aggregate CTE |

## 8. NOT EXISTS — the opposite existence test

Requirement: find active policies with no open claims.

```sql
SELECT
    p.PolicyID,
    p.PolicyReference
FROM policy p
WHERE p.PolicyStatus = 'Active'
  AND NOT EXISTS
  (
      SELECT 1
      FROM claim c
      WHERE c.PolicyID = p.PolicyID
        AND c.ClaimStatus = 'Open'
  );
```

This includes policies with no claims at all and policies that have closed claims but no open claims.

That differs from "policies with no claims whatsoever". For that requirement, remove the claim-status condition from the subquery.

## 9. Common mistakes and validation points

- **Do not confuse status with existence.** ClaimStatus describes a claim row; it cannot tell us whether a policy has any related claim rows.
- **Watch the grain.** A direct one-to-many join can multiply policy rows and policy-level financial measures.
- **Check LEFT JOIN filters.** A condition on the right-hand table in WHERE can remove unmatched rows. Decide whether it belongs in ON or WHERE.
- **Aggregate before joining when appropriate.** A CTE grouped by PolicyID can reduce claims to one row per policy.
- **Do not use EXISTS just because it is available.** If an aggregated CTE already contains only qualifying records and is inner-joined, a second existence test may be redundant.
- **Do not assume one pattern is always faster.** MySQL's optimiser, indexes, table sizes and data distribution affect performance. Use EXPLAIN when performance is a real concern.
- **Validate row counts and totals.** Compare policy counts before and after joins, check duplicate PolicyIDs, and reconcile sums to the source grain.

## 10. Practice questions

Use the practice `policy` and `claim` tables.

1. Return every policy and any related claims. What happens to a policy with three claims?
2. Return policies that have no claims at all using LEFT JOIN and IS NULL.
3. Return active policies that have at least one open claim using EXISTS.
4. Rewrite question 3 using INNER JOIN. Compare the output when a policy has multiple open claims.
5. Return every active policy, but attach only open claims. Pay attention to where the claim-status condition is placed.
6. Return every policy with claim count and total incurred amount, using a CTE to aggregate claims first.
7. Return active policies with no open claims using NOT EXISTS. Include policies that have closed claims.
8. Extend the report to include written premium. Check that joining claim detail does not inflate the policy-level premium.

## Key takeaway

Start with the business question:

1. Does a qualifying related record exist?
2. Do we need the related detail, or only a yes/no answer?
3. Do we need every parent record, including those without a match?
4. Do we need counts and amounts?
5. What should one output row represent?

Then choose the SQL pattern. The goal is not to favour JOIN or EXISTS automatically; it is to produce the correct result at the correct grain without duplicating measures.
