# SQL Learning Guide: Cumulative Window Functions

**Topic:** Running totals using SQL window functions  
**Database:** MySQL 8.0+  
**Practical application:** Cumulative premium and paid claims in Binder Triangles (Project 07)

## 1. The business question

A monthly bordereau gives us movements for each reporting period. An underwriting manager often needs to see the total accumulated up to each development month.

Example monthly paid claims:

| Development month | Monthly paid claims |
|---|---:|
| 1 | £10,000 |
| 2 | £5,000 |
| 3 | £8,000 |
| 4 | £3,000 |

The running totals are:

| Development month | Monthly paid claims | Cumulative paid claims |
|---|---:|---:|
| 1 | £10,000 | £10,000 |
| 2 | £5,000 | £15,000 |
| 3 | £8,000 | £23,000 |
| 4 | £3,000 | £26,000 |

Cumulative means: start with the first period and keep adding each period's movement through the current period.

## 2. The complete SQL expression

```sql
SUM(PaidClaims) OVER (
    PARTITION BY BinderAgreementID
    ORDER BY DevelopmentMonth
    ROWS BETWEEN UNBOUNDED PRECEDING
    AND CURRENT ROW
) AS CumulativePaidClaims
```

The expression calculates a running total separately for each binder agreement.

## 3. SUM(PaidClaims)

`SUM(PaidClaims)` adds the values in the PaidClaims column.

On its own, SUM is an aggregate function. Combined with `OVER (...)`, it becomes a window calculation that can return a result for every row rather than collapsing all rows into a single grouped result.

## 4. OVER(...)

`OVER()` defines the window of rows over which the function operates.

In plain English: calculate something across a set of related rows, while keeping the individual rows visible in the result.

That is what a triangle needs: Development Month 1 has its own row and total, Month 2 has its own row and running total, Month 3 has its own row and running total, and so on.

## 5. PARTITION BY BinderAgreementID

```sql
PARTITION BY BinderAgreementID
```

This divides the data into independent calculation groups – one partition per binder agreement.

Example:

| Binder | Development month | Paid claims |
|---|---:|---:|
| A | 1 | £10,000 |
| A | 2 | £5,000 |
| A | 3 | £8,000 |
| B | 1 | £20,000 |
| B | 2 | £4,000 |

With PARTITION BY, Binder A's cumulative totals are £10,000, £15,000 and £23,000. Binder B starts its own calculation at £20,000 and reaches £24,000 in Development Month 2.

Without PARTITION BY, the query can still run, but the total would cross binder boundaries. If rows are ordered by binder and development month, Binder B would incorrectly start at £43,000 (Binder A's £23,000 plus Binder B's £20,000).

**Stan speak:** Each binder gets its own calculation bucket.

## 6. ORDER BY DevelopmentMonth

```sql
ORDER BY DevelopmentMonth
```

This tells MySQL the sequence in which to accumulate values within each partition:

`1 → 2 → 3 → 4 → 5 → ...`

We order by development month because it represents the passage of development time. Premium and claims amounts can rise or fall; sorting by those amounts would not give us a chronological running total.

The window's ORDER BY is separate from the final display order. Add an ORDER BY to the outer SELECT if the output itself must be displayed in a particular sequence.

The data should have one row per BinderAgreementID + DevelopmentMonth for this calculation. If duplicate development months are possible within a binder, use a suitable tie-breaker or fix the aggregation grain so the running order is deterministic.

## 7. ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW

```sql
ROWS BETWEEN UNBOUNDED PRECEDING
AND CURRENT ROW
```

This defines which rows are included for the current calculation.

- `ROWS`: define the frame using rows in the ordered partition.
- `UNBOUNDED PRECEDING`: start at the first row in that partition.
- `CURRENT ROW`: stop at and include the row currently being calculated.

In plain English: **Start at the first development month for this binder and add every row up to and including the current development month.**

For Development Month 3, the frame includes Months 1, 2 and 3. It does not include Month 4.

| Current row | Rows included | Cumulative paid claims |
|---|---|---:|
| Month 1 | 1 | £10,000 |
| Month 2 | 1–2 | £15,000 |
| Month 3 | 1–3 | £23,000 |
| Month 4 | 1–4 | £26,000 |

The frame moves forward as MySQL calculates each row.

## 8. AS CumulativePaidClaims

This assigns a meaningful name to the calculated result. It is an alias in the query output, not a permanent column added to the source table.

## 9. Apply the same pattern to premium

Cumulative premium uses the same window structure, but changes the measure being summed:

```sql
SUM(GrossPremium) OVER (
    PARTITION BY BinderAgreementID
    ORDER BY DevelopmentMonth
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
) AS CumulativeGrossPremium,

SUM(NetPremium) OVER (
    PARTITION BY BinderAgreementID
    ORDER BY DevelopmentMonth
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
) AS CumulativeNetPremium
```

The pattern is unchanged; only the input measure and output alias differ.

## 10. Why cumulative premium and cumulative claims?

The loss ratio compares claims with premium over the same measurement period. Comparing cumulative claims with only the current month's premium would mix two different time bases – apples with oranges.

For a like-for-like comparison, both measures should relate to the same binder agreement and development period:

`Cumulative paid claims ÷ Cumulative premium × 100`

Confirm whether the business definition requires gross or net premium and whether claims should include paid amounts only or paid plus outstanding reserves.

## 11. Movements versus balances – an important warning

Do not cumulatively sum every financial measure automatically.

In the Binder Triangles example:

- Gross premium: monthly movement – cumulative sum is appropriate.
- Net premium: monthly movement – cumulative sum is appropriate.
- Paid claims: monthly movement – cumulative sum is appropriate.
- Outstanding reserves: month-end balance – do not add each month's balance together.

Adding month-end reserve balances would repeatedly count the same outstanding exposure. Use the reserve balance for the relevant valuation month according to the reporting definition.

## 12. Validation checks

For one binder, inspect the values in development order:

```sql
SELECT
    BinderAgreementID,
    ReportingMonth,
    DevelopmentMonth,
    CumulativeGrossPremium,
    CumulativeNetPremium,
    CumulativePaidClaims,
    OutstandingReserves
FROM vw_premium_claims_triangle
WHERE BinderAgreementID = <your BinderAgreementID>
ORDER BY DevelopmentMonth;
```

Check that:
- Each binder starts its own cumulative calculation.
- The first observed development month accumulates only its own movement.
- Each subsequent month includes all previous movements.
- Premium and claims are at the same agreement/month grain before they are joined.
- Missing reporting periods are understood. A window function cannot invent a missing month; a calendar/development-month scaffold is needed if zero-activity months must appear.
- Negative corrections or reversals are investigated rather than automatically treated as errors.

## 13. Practice exercises

### Exercise 1 – Partitioning
Binder A has £10,000 in Month 1 and £5,000 in Month 2. Binder B has £20,000 in Month 1 and £4,000 in Month 2.
1. What is Binder B's cumulative total in Month 2?
2. What happens if PARTITION BY is removed?
3. Why can SQL still run and produce a wrong business result?

### Exercise 2 – Window frame
Monthly claims are £10,000, £5,000, £8,000 and £3,000.
1. Which rows are included for Month 3?
2. What is the total?
3. Explain UNBOUNDED PRECEDING and CURRENT ROW in your own words.

### Exercise 3 – Rebuild from memory
Write the full cumulative paid-claims expression without looking. Explain SUM, OVER, PARTITION BY, ORDER BY, ROWS BETWEEN, UNBOUNDED PRECEDING and CURRENT ROW.

### Exercise 4 – Business interpretation
Why should cumulative claims be compared with cumulative premium? Explain the difference between a monthly movement and a month-end balance.

## 14. Key takeaway

- `SUM()` adds the measure.
- `OVER()` keeps the detail rows while calculating across a window.
- `PARTITION BY` keeps each binder's calculation separate.
- `ORDER BY` establishes the development sequence.
- `UNBOUNDED PRECEDING` starts at the first row in the partition.
- `CURRENT ROW` includes the row currently being calculated.

Together, these clauses create a running total for each binder agreement, from its first development period through the current period.
