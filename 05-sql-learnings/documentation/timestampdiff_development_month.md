# SQL Learning Guide: TIMESTAMPDIFF() and Development Month

**Topic:** Date differences and development-period numbering  
**Database:** MySQL 8.0+  
**Practical application:** Insurance binder development triangles (Project 07)

## 1. The business question

A binder has a Year of Account (YOA). We want to number each reporting month relative to the beginning of that YOA.

For a binder with YOA 2024:

| Reporting month | Development month |
|---|---:|
| January 2024 | 1 |
| February 2024 | 2 |
| March 2024 | 3 |
| December 2024 | 12 |
| January 2025 | 13 |
| February 2025 | 14 |

Development Month is not simply the calendar month. It is the reporting period's position relative to the start of the binder's YOA.

## 2. The complete expression

```sql
TIMESTAMPDIFF(
    MONTH,
    MAKEDATE(ba.YOA, 1),
    pb.ReportingMonth
) + 1 AS DevelopmentMonth
```

Read it from the inside out:
1. Establish the first day of the YOA.
2. Calculate the elapsed months between that date and the reporting date.
3. Add one to turn an elapsed difference into a one-based development-month number.
4. Give the calculated result the name `DevelopmentMonth`.

## 3. MAKEDATE(year, day_of_year)

```sql
MAKEDATE(ba.YOA, 1)
```

`MAKEDATE()` takes a year and a day number within that year. The second argument is **not** a month number.

- `ba.YOA` supplies the Year of Account.
- `1` means day 1 of that year: 1 January.

Examples:

| Expression | Result |
|---|---|
| `MAKEDATE(2024, 1)` | 1 January 2024 |
| `MAKEDATE(2024, 3)` | 3 January 2024 |
| `MAKEDATE(2024, 60)` | 29 February 2024 (leap year) |
| `MAKEDATE(2024, 61)` | 1 March 2024 |

We use day 1 to establish the beginning of the YOA.

## 4. TIMESTAMPDIFF(unit, start_date, end_date)

```sql
TIMESTAMPDIFF(
    MONTH,
    MAKEDATE(ba.YOA, 1),
    pb.ReportingMonth
)
```

This asks MySQL to calculate the difference between two dates in the requested unit.

- `MONTH` is the unit of measurement.
- `MAKEDATE(ba.YOA, 1)` is the start date.
- `pb.ReportingMonth` is the reporting date on the current row.

In plain English: **How many months have elapsed between 1 January of this YOA and this reporting date?**

Example:

```sql
SELECT TIMESTAMPDIFF(
    MONTH,
    '2024-01-01',
    '2024-03-01'
) AS MonthsElapsed;
```

Result: `2`.

The unit can be changed. For the same two dates in leap year 2024:

```sql
SELECT TIMESTAMPDIFF(
    DAY,
    '2024-01-01',
    '2024-03-01'
) AS DaysElapsed;
```

Result: `60` days. The dates have not changed; only the measurement unit has changed.

## 5. Why do we add 1?

When the start and reporting dates are both in January, the elapsed month difference is zero:

```sql
SELECT TIMESTAMPDIFF(
    MONTH,
    '2024-01-01',
    '2024-01-01'
);
```

Result: `0`.

But the business triangle calls January Development Month 1. We therefore add one.

| Reporting date | Elapsed months | + 1 | DevelopmentMonth |
|---|---:|---:|---:|
| 1 Jan 2024 | 0 | 1 | 1 |
| 1 Feb 2024 | 1 | 1 | 2 |
| 1 Mar 2024 | 2 | 1 | 3 |
| 1 Dec 2024 | 11 | 1 | 12 |
| 1 Jan 2025 | 12 | 1 | 13 |

The `+ 1` converts a zero-based elapsed-month difference into one-based business numbering. Without it, every result would be one lower than the intended development-month number.

## 6. What does AS DevelopmentMonth do?

`AS DevelopmentMonth` names the calculated output column. It does not create a permanent column in the underlying table. Later query stages can refer to the calculated value by this alias.

## 7. Date convention and edge cases

The Project 07 data uses monthly reporting dates consistently, represented at the start of each month. This convention matters: `TIMESTAMPDIFF(MONTH, ...)` calculates complete month intervals, not merely a subtraction of calendar-month numbers.

If reporting dates use mixed day numbers (for example, month-end dates in one source and first-of-month dates in another), the result may not match the intended development index. Validate or normalise the reporting date convention before calculating development month.

Also validate that the reporting date is not earlier than the YOA start date. A negative elapsed interval would produce an invalid development period for this triangle.

## 8. Practice

For YOA 2024 and ReportingMonth = 1 January 2025:

1. What date does `MAKEDATE(2024, 1)` return?
2. What does `TIMESTAMPDIFF(MONTH, '2024-01-01', '2025-01-01')` return?
3. What is the DevelopmentMonth after adding one?
4. Why is January 2025 Development Month 13 rather than Development Month 1?

**Key takeaway:** `MAKEDATE` establishes the YOA start date, `TIMESTAMPDIFF` measures elapsed time, and `+ 1` converts that elapsed difference into the business's development-month numbering.
