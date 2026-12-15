# A Chilled Guide to CAST(), NULLs and Aggregate Functions

**Project:** 05 – SQL Learnings  
**Database:** MySQL 8.0+  
**Theme:** Getting data into a sensible shape, understanding what is missing, and calculating totals without losing the business meaning.

---

## 1. What are we trying to learn?

This lesson brings together a handful of SQL tools that often appear in the same piece of work:

- `CAST()` changes the data type of an expression.
- `DECIMAL` is useful for exact financial values.
- A CTE gives us a tidy place to prepare data before calculating.
- `COALESCE()` can provide a fallback when a value is NULL.
- `REGEXP` can help test whether text looks like a valid number.
- Aggregate functions summarise data: `COUNT()`, `SUM()`, `AVG()`, `MIN()` and `MAX()`.

The bigger lesson is that SQL is not just about making a query run. We need to understand what the source values mean before we convert, replace or aggregate them.

We'll use insurance premium examples throughout.

---

## 2. CAST() – changing the data type

Imagine a premium has arrived in a staging table as text:

```text
'1250.5678'
```

It looks like a number, but SQL may be holding it as a character string. If we want to perform reliable financial calculations, we should make the intended numeric type clear.

```sql
SELECT
    CAST(GrossPremium AS DECIMAL(12,2)) AS GrossPremium
FROM Premium_Bdx;
```

Read this as:

> Take GrossPremium and convert it into a DECIMAL value with 12 digits in total and 2 digits after the decimal point.

### What does DECIMAL(12,2) mean?

- 12 = the total number of digits.
- 2 = the number of digits after the decimal point.
- That leaves up to 10 digits before the decimal point.

For example:

| Original value | DECIMAL(12,2) |
|---:|---:|
| 1250.5678 | 1250.57 |
| 1250.5 | 1250.50 |
| 1250 | 1250.00 |
| 0 | 0.00 |

The conversion rounds to two decimal places.

**Why DECIMAL for money?** DECIMAL stores exact decimal values. Approximate floating-point types can introduce small precision differences, which are generally not what we want when working with premiums, claims or balances.

### CAST inside an aggregate

We can convert a value as part of a calculation:

```sql
SELECT
    BinderAgreementID,
    SUM(CAST(GrossPremium AS DECIMAL(12,2))) AS TotalGrossPremium
FROM Premium_Bdx
GROUP BY BinderAgreementID;
```

This says: convert each premium to the required numeric type, then add the values for each BinderAgreementID.

One caution: CAST is not a complete validation process. If the source contains text such as 'Unknown', we should identify and handle that value deliberately rather than assuming it is a valid amount.

---

## 3. Use a CTE to prepare the data first

A CTE can make a query easier to read by separating preparation from calculation.

```sql
WITH CleanPremium AS
(
    SELECT
        RawRecordID,
        CAST(GrossPremium AS DECIMAL(12,2)) AS GrossPremium
    FROM staging_policy_data
)
SELECT
    SUM(GrossPremium) AS TotalPremium,
    AVG(GrossPremium) AS AveragePremium,
    MIN(GrossPremium) AS LowestPremium,
    MAX(GrossPremium) AS HighestPremium
FROM CleanPremium;
```

Think of the query in two stages:

1. **The CTE prepares the values** that the outer query will use.
2. **The outer SELECT calculates** the summary measures.

A CTE is a named result set for the duration of that statement. It does not permanently change the source table, and it does not create a permanent database table.

This separation becomes especially useful when several calculations need to use the same prepared value.

---

## 4. COALESCE() – what should happen when a value is NULL?

`COALESCE()` returns the first expression in its list that is not NULL.

```sql
COALESCE(GrossPremium, 0.00)
```

In plain English:

> If GrossPremium is present, use it. If it is NULL, return zero instead.

We can combine it with CAST:

```sql
COALESCE(
    CAST(GrossPremium AS DECIMAL(12,2)),
    0.00
)
```

But there is a very important business question here:

**Should a missing premium really be treated as zero?**

Not necessarily. Replacing NULL with zero is a business decision, not just a formatting choice.

### Three values that must not be confused

| Source value | What it tells us | Possible treatment |
|---|---|---|
| `NULL` | No value is recorded, or it is not known | Investigate or retain as missing |
| `0.00` | A numeric zero has been explicitly recorded | Keep as zero if valid |
| `Unknown` | The source contains text that needs interpretation | Preserve and raise for review |

There may also be a source value such as `Arrears`. That could describe a particular business situation, but we need an agreed rule before deciding how it affects a premium calculation.

For example, a zero premium might be valid because no premium has yet been received at bind. That is different from a premium that has not been supplied at all.

**Key principle:** do not silently turn different business meanings into the same numeric value. Preserve the original source value and record the reason when a value needs investigation.

---

## 5. REGEXP – checking whether text looks numeric

Before converting text into a number, we can test whether it matches an expected pattern.

For example:

```sql
GrossPremium REGEXP '^[0-9]+([.][0-9]{1,2})?$'
```

This pattern accepts:

- One or more digits.
- Optionally, a decimal point followed by one or two digits.

Examples:

| Value | Matches this pattern? |
|---|---|
| `1250` | Yes |
| `1250.5` | Yes |
| `1250.50` | Yes |
| `Unknown` | No |
| `ten pounds` | No |
| `12.345` | No |
| `-25.00` | No |

We can use it in a CASE expression:

```sql
SELECT
    RawRecordID,
    GrossPremium AS OriginalGrossPremium,
    CASE
        WHEN GrossPremium REGEXP '^[0-9]+([.][0-9]{1,2})?$'
        THEN CAST(GrossPremium AS DECIMAL(12,2))
        ELSE NULL
    END AS GrossPremiumNumeric
FROM staging_policy_data;
```

This is an illustrative validation rule, not a complete production rule. It deliberately does not accept negative values, thousands separators, currency symbols or more than two decimal places. Those rules need to be agreed for the particular data source.

Notice that the original value is still selected. That gives us a way to compare the source value with the converted result.

In a proper staging and validation pipeline, we would normally record invalid values in an exception process rather than quietly discard the reason they failed.

---

## 6. NULL – the value that changes how aggregates behave

Let's use a small example:

| Policy | GrossPremium |
|---|---:|
| A | 1,000.00 |
| B | 2,000.00 |
| C | NULL |
| D | 0.00 |

There are four policies, but only three have a non-NULL premium value.

This is where the aggregate functions behave differently.

### COUNT(*)

```sql
SELECT COUNT(*) AS PolicyRows
FROM Premium_Bdx;
```

Counts rows. It counts the row for policy C even though GrossPremium is NULL.

In our example: **4**.

### COUNT(GrossPremium)

```sql
SELECT COUNT(GrossPremium) AS ReportedPremiumValues
FROM Premium_Bdx;
```

Counts non-NULL values in that column. It includes zero because zero is a real numeric value.

In our example: **3**.

### SUM(GrossPremium)

```sql
SELECT SUM(GrossPremium) AS TotalPremium
FROM Premium_Bdx;
```

SUM ignores NULL values and includes zero.

In our example: **3,000.00**.

### AVG(GrossPremium)

```sql
SELECT AVG(GrossPremium) AS AveragePremium
FROM Premium_Bdx;
```

AVG ignores NULL values. It includes zero in the calculation.

In our example:

```text
(1,000 + 2,000 + 0) / 3 = 1,000
```

The average is **1,000.00**.

If we deliberately replaced NULL with zero before calculating the average, the result would be:

```text
(1,000 + 2,000 + 0 + 0) / 4 = 750
```

Neither answer is automatically correct. It depends on the business definition of the average and what a missing premium represents.

### WHERE GrossPremium IS NOT NULL

```sql
SELECT
    PolicyID,
    GrossPremium
FROM Premium_Bdx
WHERE GrossPremium IS NOT NULL;
```

This explicitly removes rows with NULL GrossPremium from the result set. It does not remove zero values.

There is a useful distinction:

- `WHERE GrossPremium IS NOT NULL` filters rows out of the query result.
- Aggregate functions such as SUM and AVG have built-in behaviour that ignores NULL values during their calculation.

---

## 7. MIN() and MAX() – the lowest and highest values

We should consider both ends of the range, not just the total and average.

```sql
SELECT
    BinderAgreementID,
    MIN(GrossPremium) AS LowestPremium,
    MAX(GrossPremium) AS HighestPremium
FROM Premium_Bdx
GROUP BY BinderAgreementID;
```

- `MIN()` returns the lowest non-NULL value.
- `MAX()` returns the highest non-NULL value.
- Both ignore NULL values.
- Both include zero.

For example, if the values are 1,000, 2,000, NULL and 0:

- MIN = 0
- MAX = 2,000

If every value in a group is NULL, MIN and MAX return NULL. They do not invent a zero.

---

## 8. Aggregate function cheat sheet

| Function | What it does | How it treats NULL |
|---|---|---|
| `COUNT(*)` | Counts rows | Counts every row |
| `COUNT(column)` | Counts non-NULL values in a column | Ignores NULL |
| `SUM(column)` | Adds values | Ignores NULL |
| `AVG(column)` | Calculates the average | Ignores NULL |
| `MIN(column)` | Finds the lowest value | Ignores NULL |
| `MAX(column)` | Finds the highest value | Ignores NULL |

Remember: zero is not NULL. A zero is included in COUNT(column), SUM, AVG, MIN and MAX.

---

## 9. Bringing the ideas together

Here is a practical query that gives us a useful premium summary by binder agreement.

```sql
WITH PremiumPreparation AS
(
    SELECT
        BinderAgreementID,
        RawRecordID,
        CASE
            WHEN GrossPremium REGEXP '^[0-9]+([.][0-9]{1,2})?$'
            THEN CAST(GrossPremium AS DECIMAL(12,2))
            ELSE NULL
        END AS GrossPremiumNumeric
    FROM staging_policy_data
)
SELECT
    BinderAgreementID,
    COUNT(*) AS SourceRows,
    COUNT(GrossPremiumNumeric) AS ValidPremiumValues,
    SUM(GrossPremiumNumeric) AS TotalPremium,
    AVG(GrossPremiumNumeric) AS AveragePremium,
    MIN(GrossPremiumNumeric) AS LowestPremium,
    MAX(GrossPremiumNumeric) AS HighestPremium
FROM PremiumPreparation
GROUP BY BinderAgreementID;
```

This query is a learning example. It shows how preparation and aggregation fit together, but it does not replace a full validation and exception process.

In a production pipeline, we would also want to report how many source values failed validation and why. We would not want invalid text to disappear into a NULL without an audit trail.

---

## 10. A few questions to test your understanding

Try these without running the SQL first.

1. What is the difference between `COUNT(*)` and `COUNT(GrossPremium)`?
2. If a premium is NULL, does SUM include it?
3. If a premium is zero, does AVG include it?
4. If a group contains 500, NULL and 0, what does MIN return?
5. If every value in a group is NULL, what do MIN and MAX return?
6. Why might replacing NULL with zero distort an average?
7. Why is `Unknown` not the same thing as NULL?
8. Why might we use a CTE to convert a value before aggregating it?
9. What does `DECIMAL(12,2)` tell MySQL?
10. Why should we keep the original source value when validating and converting data?

---

## 11. The business analyst's takeaway

The SQL functions are useful, but the real skill is knowing when and why to use them.

- **CAST** makes the intended data type explicit.
- **DECIMAL** gives us exact decimal arithmetic for financial values.
- **CTEs** help separate preparation from calculation.
- **REGEXP** can test whether text follows an expected format.
- **COALESCE** can supply a fallback for NULL, but only when the business rule supports it.
- **COUNT, SUM, AVG, MIN and MAX** each answer a different question.
- **NULL, zero and text such as Unknown** must retain their different meanings.

For insurance data, this matters. A premium that is genuinely zero, a premium that has not been reported, and a premium whose source value cannot be understood are three different situations. Treating them as one can distort reporting and hide data-quality problems.

The best habit is to ask:

> What does this value mean in the business, and what should the report do with it?

Then write the SQL to implement that decision.

---

*Learning note: Project 05 – SQL Learnings. This lesson captures the practical discussion and examples developed during the December 2026 SQL sessions.*
