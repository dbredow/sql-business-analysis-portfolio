# Power BI build notes

## Current report
- PBIX working file: **PPP Triangles.pbix** (saved locally).
- Report title: **PPP Travel & PA — Premium and Claims Development Triangle**.
- Subtitle: **PPP Travel & PA | Valuation: 31 December 2025 | Currency: GBP**.
- Matrix hierarchy: DevelopmentMonth in Rows; YOA then Metric in Columns; Sum of Value in Values.
- Metrics: Gross Premium, Net Premium, Paid Claims, Reserves and LR%.
- MetricSort is used to control metric display order.
- Metric-specific background formatting is applied through Cell elements → Background color → fx → Field value, based on the Metric Colour DAX measure.

## Metric colour measure
The measure maps the Metric label to a hex colour. Adjust the colour codes to suit the report theme.

```dax
Metric Colour =
SWITCH(
    SELECTEDVALUE('vw_premium_claims_triangle'[Metric]),
    "Gross Premium", "#DCE6F1",
    "Net Premium", "#E2F0D9",
    "Paid Claims", "#FCE4D6",
    "Reserves", "#FFF2CC",
    "LR%", "#E4DFEC",
    "#FFFFFF"
)
```

In conditional formatting, use:
- Format style: Field value
- Apply to: Values and totals
- What field should we base this on?: Metric Colour
- Summarization: First

## Data reshape
For a dynamic Matrix, use the long-format development view where possible. If reshaping the wide table in Power Query:
1. Keep DevelopmentMonth as the identifier.
2. Unpivot the remaining columns.
3. Split Attribute into Metric and YOA.
4. Set data types and validate.
5. Build the Matrix with DevelopmentMonth in Rows, YOA then Metric in Columns and Value in Values.

## Monthly refresh considerations
For a new month belonging to an existing YOA, the intended refresh sequence is:
1. Load and validate the new monthly records in MySQL.
2. Refresh the SQL views.
3. Refresh the Power BI model.
4. Check the latest DevelopmentMonth, cumulative values, reserves and loss ratio.

The SQL window calculations should extend when new monthly rows are added, provided there is no hard-coded reporting-month cutoff. Verify this with a controlled test.

The current wide SQL pivot has explicit YOA columns (2021–2025). A new YOA may therefore require an updated pivot query and a Power BI schema refresh. Prefer the long-format view for dynamic YOA expansion, subject to testing.

## Formatting and validation
- Format monetary values as GBP.
- LossRatio values are stored as 25.10 to represent 25.10%; do not apply a percentage format that multiplies by 100 again.
- Confirm the business definition and gross/net denominator for LossRatio before production use.
- SQL checks passed: 60 development-month rows; YOA 2021 reaches month 60; YOA 2025 reaches month 12; later periods for newer YOAs are NULL.
