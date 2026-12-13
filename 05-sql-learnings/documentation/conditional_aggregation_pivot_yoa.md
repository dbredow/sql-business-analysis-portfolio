# SQL Learning Guide: Conditional Aggregation – Pivoting YOA Rows into Columns

**Topic:** Conditional aggregation and manual pivoting  
**Database:** MySQL 8.0+  
**Practical application:** Presenting insurance development triangles by Year of Account (YOA)

## 1. The business question

Our source view, `vw_premium_claims_development`, is arranged in a row-based structure. Each row represents a development period for a Year of Account (and, depending on the view's grain, potentially a binder or another grouping).

A simplified source might look like this:

| YOA | DevelopmentMonth | CumulativeGrossPremium | CumulativePaidClaims |
|---:|---:|---:|---:|
| 2021 | 1 | 100,000 | 20,000 |
| 2021 | 2 | 150,000 | 35,000 |
| 2022 | 1 | 120,000 | 15,000 |
| 2022 | 2 | 180,000 | 28,000 |

For a triangle-style report, we want one row per DevelopmentMonth and separate columns for each YOA:

| DevelopmentMonth | Gross Premium 2021 | Claims 2021 | Gross Premium 2022 | Claims 2022 |
|---:|---:|---:|---:|---:|
| 1 | 100,000 | 20,000 | 120,000 | 15,000 |
| 2 | 150,000 | 35,000 | 180,000 | 28,000 |

This is a **pivot**: values that were stored down rows (YOA 2021, 2022, 2023...) are spread across columns.

MySQL does not have a built-in `PIVOT` operator like some other database systems. A common MySQL approach is conditional aggregation using `SUM(CASE WHEN ... THEN ... END)`.

## 2. The core pattern

```sql
SELECT
    DevelopmentMonth,

    SUM(
        CASE
            WHEN YOA = 2021
            THEN CumulativeGrossPremium
        END
    ) AS CumulativeGrossPremium_YOA_2021,

    SUM(
        CASE
            WHEN YOA = 2022
            THEN CumulativeGrossPremium
        END
    ) AS CumulativeGrossPremium_YOA_2022

FROM vw_premium_claims_development
GROUP BY DevelopmentMonth
ORDER BY DevelopmentMonth;
```

Read this in plain English:

1. Group the source rows by DevelopmentMonth.
2. For the 2021 output column, keep the premium value only when YOA is 2021.
3. For the 2022 output column, keep the premium value only when YOA is 2022.
4. SUM the matching values within each development-month group.
5. Return one output row for each DevelopmentMonth.

The CASE expression decides which rows contribute to a particular output column. SUM combines those contributions into the grouped result.

## 3. Break down the expression

```sql
SUM(
    CASE
        WHEN YOA = 2021
        THEN CumulativeGrossPremium
    END
) AS CumulativeGrossPremium_YOA_2021
```

| Component | What it does |
|---|---|
| `CASE` | Starts a conditional expression. |
| `WHEN YOA = 2021` | Tests whether the current source row belongs to YOA 2021. |
| `THEN CumulativeGrossPremium` | Returns the premium value for a matching row. |
| No `ELSE` | Returns NULL for rows that do not match. |
| `SUM(...)` | Adds the non-NULL values in the current DevelopmentMonth group. |
| `AS ...` | Gives the resulting pivoted column a clear name. |

For a row where YOA is 2022, the CASE expression for the 2021 column returns NULL. SUM ignores NULL values, so that row does not contribute to the 2021 result.

## 4. Why GROUP BY DevelopmentMonth?

```sql
GROUP BY DevelopmentMonth
```

This defines the grain of the final output: one row per DevelopmentMonth.

The YOA values are no longer separate rows in the final result. They become separate columns through the conditional aggregation.

The outer `ORDER BY DevelopmentMonth` controls the order in which those final rows are displayed. It is not what performs the pivot.

## 5. Applying the pattern to multiple measures

The same CASE pattern can be repeated for each measure:

- Cumulative gross premium
- Cumulative net premium
- Cumulative paid claims
- Outstanding reserves
- Loss ratio

For each measure and each YOA, the condition changes the selected YOA and the THEN expression changes the measure.

This is why the SELECT list can become long. The logic is repetitive, but each output column has a specific meaning.

## 6. Understanding the SUM – an important grain check

SUM is not just a formatting requirement. It is an aggregation, so understand how many source rows can exist for each combination of:

`YOA + DevelopmentMonth`

If the source view has exactly one row for each YOA and DevelopmentMonth, SUM simply returns that one matching value. In that case, it is acting as the aggregation required by the pivot.

If the view contains several rows for the same YOA and DevelopmentMonth (for example, one row per binder), SUM adds them together. That may be exactly what is wanted when producing a total across binders, but only if the measures are additive and the business wants that level of consolidation.

Before pivoting, inspect the grain:

```sql
SELECT
    YOA,
    DevelopmentMonth,
    COUNT(*) AS RowCount
FROM vw_premium_claims_development
GROUP BY
    YOA,
    DevelopmentMonth
HAVING COUNT(*) > 1
ORDER BY
    YOA,
    DevelopmentMonth;
```

If this returns rows, investigate whether those multiple records should be added together or whether another grouping key is missing from the final report.

## 7. A warning about LossRatio

The original example uses:

```sql
SUM(
    CASE
        WHEN YOA = 2021
        THEN LossRatio
    END
) AS LossRatio_YOA_2021
```

This is only safe when there is one already-calculated LossRatio value per YOA and DevelopmentMonth, or when the business has explicitly defined a valid additive ratio (which is unusual).

If there are multiple binders or records per YOA and DevelopmentMonth, **do not add their loss ratios together**. Ratios are generally not additive.

Instead, aggregate the underlying financial measures first and calculate the ratio from those totals. For example, if the agreed definition is (cumulative paid claims + outstanding reserves) divided by cumulative gross premium:

```sql
ROUND(
    (SUM(CumulativePaidClaims) + SUM(OutstandingReserves))
    / NULLIF(SUM(CumulativeGrossPremium), 0) * 100,
    2
) AS LossRatio_YOA_2021
```

That expression must be applied to the rows for the relevant YOA, for example inside a conditional aggregation pattern or a prior grouped query. Confirm the actual business definition of the loss ratio (gross or net premium, paid-only or paid-plus-reserves) before using it in reporting.

## 8. NULL versus zero

The original pattern omits ELSE:

```sql
CASE WHEN YOA = 2021 THEN CumulativeGrossPremium END
```

When a row does not match, CASE returns NULL. SUM ignores those NULL values. If no matching value exists in a group, the SUM result is NULL.

You could write `ELSE 0`:

```sql
SUM(
    CASE
        WHEN YOA = 2021 THEN CumulativeGrossPremium
        ELSE 0
    END
) AS CumulativeGrossPremium_YOA_2021
```

This can make a missing YOA/development combination display as zero when a group exists because of other rows. But zero and missing data are not always the same business meaning. Choose deliberately:
- Use NULL when no matching observation should remain visibly missing.
- Use zero when the reporting definition says the missing combination represents zero activity.

Also remember that this query can only return DevelopmentMonth groups that exist in the source. To display every development month even when no YOA has a record for it, use a development-month/calendar scaffold and left join the data.

## 9. Reading the full YOA pattern

The original query repeats this structure for each YOA:

```sql
SUM(
    CASE
        WHEN YOA = 2021
        THEN CumulativeGrossPremium
    END
) AS CumulativeGrossPremium_YOA_2021
```

Then it repeats the same structure for the other measures and other years. For YOA 2022, change the condition to `YOA = 2022`; for cumulative net premium, change the measure to `CumulativeNetPremium`.

This repetition is explicit and easy to inspect. If the list of years changes frequently, dynamic SQL can generate the columns, but that adds complexity. For a fixed set of reporting years, a manually written SELECT is often clear and maintainable.

## 10. Common mistakes

1. **Wrong output grain:** grouping only by DevelopmentMonth intentionally combines all other source dimensions. Include additional grouping columns if the report needs separate results by binder, product or business.
2. **Summing ratios:** loss ratios and other percentages are generally non-additive. Recalculate them from their aggregated numerators and denominators.
3. **Unexpected duplicates:** multiple rows per YOA and DevelopmentMonth may be summed. Check the source grain before trusting the output.
4. **Confusing CASE and GROUP BY:** CASE creates the conditional values; GROUP BY defines the rows in the final result.
5. **Assuming missing periods appear:** a pivot cannot create source rows that do not exist. Use a scaffold if every development month must be shown.
6. **Using ELSE 0 automatically:** zero activity and missing data may have different meanings.
7. **Forgetting the final sort:** GROUP BY does not guarantee the display order; use ORDER BY explicitly.

## 11. Practice exercises

### Exercise 1 – Explain the pattern
In your own words, explain what each part does:
- `WHEN YOA = 2021`
- `THEN CumulativeGrossPremium`
- `SUM(...)`
- `GROUP BY DevelopmentMonth`

### Exercise 2 – Add another measure
Write a conditional aggregation column for YOA 2021 using `CumulativeNetPremium`.

### Exercise 3 – Add a new YOA
Write two columns for YOA 2026:
- Cumulative gross premium
- Cumulative paid claims

### Exercise 4 – Think about the grain
Suppose the source view has three binders for YOA 2021 in Development Month 1. What will SUM do? When would that be correct?

### Exercise 5 – Challenge the ratio
If the three binders have loss ratios of 40%, 60% and 100%, should the overall loss ratio be 200%? Explain why or why not. What underlying values would you need to calculate the correct combined ratio?

## 12. Key takeaway

Conditional aggregation is a practical way to pivot row-based data into columns in MySQL.

- `CASE` decides which source rows contribute to each output column.
- `SUM` aggregates those contributions.
- `GROUP BY` defines the grain of the final rows.
- The source grain determines whether the aggregation is valid.
- Ratios should generally be recalculated from aggregated components rather than summed.

**In plain English:** We are grouping the data by Development Month, then creating a separate column for each YOA and measure. Each CASE expression selects the right year's value, and SUM brings that value into the correct column.
