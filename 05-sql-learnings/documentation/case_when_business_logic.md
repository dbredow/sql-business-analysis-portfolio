# SQL Learning Guide: CASE WHEN – Turning Business Rules into Data

**Topic:** Conditional logic in SQL  
**Database:** MySQL 8.0+  
**Applications:** Financial transaction classification and business-performance indicators

## 1. What problem does CASE solve?

A database often stores codes, amounts and raw measures. The business user, however, wants meaningful categories and measures.

For example:
- A transaction type ID is just a code until we define what it means.
- A premium growth percentage becomes more useful when classified as Good, Watch or Poor.
- A claims movement can be converted into a business measure using a rule.

`CASE` allows SQL to apply business rules to data and return a meaningful result.

Think of it as SQL asking a sequence of questions:

**When this condition is true, return this result. Otherwise, check the next condition. If none match, return the ELSE result.**

## 2. Basic CASE structure

```sql
CASE
    WHEN condition_1 THEN result_1
    WHEN condition_2 THEN result_2
    WHEN condition_3 THEN result_3
    ELSE default_result
END AS NewColumn
```

Breakdown:

| Component | Meaning |
|---|---|
| `CASE` | Start the conditional expression |
| `WHEN` | Test a condition |
| `THEN` | Return this value when the condition is true |
| `ELSE` | Return a fallback when no WHEN condition matches |
| `END` | Finish the CASE expression |
| `AS NewColumn` | Name the calculated output |

SQL evaluates the WHEN conditions in order and returns the result for the first matching condition. If ELSE is omitted and no condition matches, the result is NULL.

## 3. Example A – Convert transaction types into claim cost

This is a useful insurance example because it turns transaction codes into a business measure.

Imagine the transaction table contains:

| TransactionTypeID | TransactionAmount | Business meaning |
|---:|---:|---|
| 2 | £1,000 | Paid claim |
| 3 | £200 | Claim recovery |
| 1 | £500 | Premium (not part of claim cost) |

Suppose the agreed business rule is:
- Paid claims increase claim cost.
- Recoveries reduce claim cost.
- Other transaction types contribute zero to this measure.

The SQL expression is:

```sql
SUM(
    CASE
        WHEN TransactionTypeID = 2 THEN TransactionAmount
        WHEN TransactionTypeID = 3 THEN -TransactionAmount
        ELSE 0
    END
) AS ClaimCost
```

Read it in plain English:

1. If the transaction type is 2, add the transaction amount.
2. If the transaction type is 3, subtract the transaction amount.
3. For any other transaction type, contribute zero.
4. SUM the resulting signed values to calculate claim cost.

Example:

`£1,000 - £200 + £0 = £800`

The important idea is that SQL is not merely adding amounts. It is applying an insurance business definition to decide how each transaction contributes to the measure.

**Business-rule warning:** Transaction type IDs and sign conventions must be confirmed against the actual transaction reference data. This example assumes ID 2 means paid claim and ID 3 means recovery. Do not copy those IDs into a production query without validating the lookup table.

## 4. Why put CASE inside SUM()?

```sql
SUM(CASE WHEN ... THEN ... ELSE ... END)
```

The inner CASE decides what each row contributes. The outer SUM adds those row-level contributions together.

This is often called conditional aggregation.

It is useful when one query needs to calculate several business measures from the same transaction table.

For example:

```sql
SELECT
    PolicyID,
    SUM(
        CASE
            WHEN TransactionTypeID = 2 THEN TransactionAmount
            WHEN TransactionTypeID = 3 THEN -TransactionAmount
            ELSE 0
        END
    ) AS ClaimCost
FROM PolicyTransaction
GROUP BY PolicyID;
```

This returns one claim-cost measure per policy, assuming the transaction table and column names match the actual schema.

## 5. Example B – Classify performance as Good, Watch or Poor

CASE can also convert a numeric measure into a business category for reporting.

For example, suppose the business has agreed that premium growth should be classified as:
- 10% or more: Good
- 0% or more but below 10%: Watch
- Below 0%: Poor

```sql
CASE
    WHEN PremiumGrowthPct >= 10 THEN 'Good'
    WHEN PremiumGrowthPct >= 0 THEN 'Watch'
    ELSE 'Poor'
END AS PremiumGrowthStatus
```

Notice the order:
- A value of 12 matches the first condition and returns Good.
- A value of 5 does not match the first condition, but matches the second and returns Watch.
- A value of -3 matches neither and returns Poor.

Because SQL stops at the first matching WHEN, condition order matters. Put the most specific or highest-priority conditions first.

The thresholds above are illustrative. Actual Good/Watch/Poor boundaries must be agreed with the business.

## 6. CASE can create RAG indicators

A similar approach can create Red/Amber/Green indicators for a Power BI report.

```sql
CASE
    WHEN NetPaidLossRatio > 80 THEN 'Red'
    WHEN NetPaidLossRatio > 60 THEN 'Amber'
    ELSE 'Green'
END AS LossRatioRAG
```

This example assumes higher loss ratios are less favourable and uses illustrative thresholds. Confirm the business definition, direction and thresholds before using it in management reporting.

The useful pattern is:
1. Calculate a measure.
2. Apply agreed thresholds using CASE.
3. Return a readable category.
4. Use that category in a report or dashboard.

## 7. CASE versus WHERE

These clauses do different jobs.

- `WHERE` filters rows out of the result.
- `CASE` keeps the row but changes the value returned for that row.

For example, WHERE could remove all non-claim transactions. CASE can retain all transactions but make non-claim transactions contribute zero to a claim-cost calculation.

Choose based on the business requirement.

## 8. Common mistakes and controls

1. **Missing ELSE:** unmatched rows become NULL. Decide whether NULL or a default value is appropriate.
2. **Wrong condition order:** an earlier WHEN can catch a value before a later condition is reached.
3. **Unverified codes:** do not assume a TransactionTypeID's meaning; join to or check the reference table.
4. **Unagreed thresholds:** Good/Watch/Poor and RAG bands are business rules, not universal SQL standards.
5. **Mixed data types:** return compatible types from each THEN and ELSE branch.
6. **NULL inputs:** comparisons with NULL are not true; handle missing measures explicitly when the business rule requires it.
7. **Sign conventions:** confirm whether recoveries, reversals and adjustments should be positive or negative in the target measure.

## 9. Practice exercises

### Exercise 1 – Explain the claim-cost rule
Using the transaction example, explain why the recovery is subtracted and why the reserve and adjustment transactions contribute zero under the example rule.

### Exercise 2 – Add a new transaction type
Suppose transaction type 4 is a claim expense that should increase claim cost. Add another WHEN condition.

### Exercise 3 – Create a performance category
Write a CASE expression that returns:
- 'Good' when BrokerRetentionPct is 90 or above.
- 'Watch' when it is 80 or above but below 90.
- 'Poor' otherwise.

### Exercise 4 – Think like a Business Analyst
A stakeholder asks for a Red/Amber/Green claims indicator. What questions would you ask before writing the CASE expression? Consider measure definition, thresholds, direction, NULLs and reporting grain.

## 10. Key takeaway

CASE translates business rules into SQL logic. It can turn codes into meaningful financial measures, classify performance, and create reporting indicators. The SQL syntax is straightforward; the important analytical work is confirming that the business rules, codes, thresholds and sign conventions are correct.
