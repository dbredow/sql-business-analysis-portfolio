# Power BI build notes

Target Matrix: DevelopmentMonth in Rows; YOA in Columns; CumulativeGrossPremium, CumulativeNetPremium, CumulativePaidClaims, OutstandingReserves and LossRatio in Values.

The wide/pivoted SQL output is currently loaded into Power BI. For a dynamic Matrix, connect to the long-format vw_premium_claims_triangle view or reshape the wide data in Power Query:
1. Transform Data and select the wide table.
2. Keep DevelopmentMonth as the identifier.
3. Unpivot the remaining columns.
4. Split Attribute into Metric and YOA.
5. Set data types and validate.
6. Build the Matrix with DevelopmentMonth in Rows, YOA in Columns and the five measures as values.

SQL checks passed: 60 development-month rows; YOA 2021 reaches month 60; YOA 2025 reaches month 12; later periods for newer YOAs are NULL.

Format money as GBP. SQL LossRatio stores 25.10 to mean 25.10%; avoid percentage formatting that multiplies it by 100 again. Confirm the business definition and gross/net denominator before production use.
