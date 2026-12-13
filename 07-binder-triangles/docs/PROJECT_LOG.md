# Project 07 development log

## SQL and data model
- Binder family is the stable grouping; each YOA has its own annual Binder_Agreement, UMR and AgreementNumber.
- Source fact grain: BinderAgreementID + ProductClass + ReportingMonth.
- ProductClass: Travel or PA.
- Development view grain: BinderAgreementID + ReportingMonth, combining Travel and PA after separate aggregation.
- Valuation cut-off for the synthetic example: 31 December 2025.
- Synthetic coverage: YOA 2021=60 months; 2022=48; 2023=36; 2024=24; 2025=12.
- Premium and paid claims are monthly movements; outstanding reserves are month-end balances.
- DevelopmentMonth is months from 1 January of YOA to ReportingMonth, plus one.
- Window functions calculate cumulative gross premium, cumulative net premium and cumulative paid claims by agreement.
- Premium and claims are joined only after independent aggregation to avoid many-to-many multiplication.
- Current illustrative LossRatio = (CumulativePaidClaims + OutstandingReserves) / CumulativeGrossPremium * 100. Confirm business definition and denominator before production use.
- Validation: 360 premium rows; 360 claims rows; 180 development-view rows; 60 wide-triangle rows. YOA 2021 ends at development month 60; YOA 2025 ends at month 12; unavailable periods are NULL.

## Power BI work completed (13 December 2026)
- Loaded the wide triangle output into Power BI.
- Unpivoted the wide output and split Attribute into Metric and YOA to produce a long-format dataset for the Matrix.
- Built the Matrix with DevelopmentMonth in Rows, YOA and Metric in Columns, and Sum of Value in Values.
- Confirmed the desired hierarchy: each YOA has its five metrics nested underneath.
- Added report title: “PPP Travel & PA — Premium and Claims Development Triangle”.
- Added subtitle: “PPP Travel & PA | Valuation: 31 December 2025 | Currency: GBP”.
- Created a MetricSort column and used Sort by column to order the metrics.
- Added a DAX Metric Colour measure and used conditional formatting (Background color → Field value) based on Metric to apply subtle metric-specific cell colours.
- Saved the Power BI working file locally as PPP Triangles.pbix.

## Next steps
1. Finish visual polish: review font sizes, column widths, row shading, alignment and fit-to-page/readability.
2. Test a new reporting month for an existing YOA: insert monthly records, refresh SQL views, refresh Power BI and confirm DevelopmentMonth extends automatically.
3. Test a new binder agreement: create agreement master data, load facts and confirm it appears without rewriting the underlying calculations.
4. Review SQL pivot logic: the current wide output explicitly pivots YOA 2021–2025. A new YOA may require a SQL change. Assess the long-format view as the dynamic reporting source.
5. Confirm LossRatio definition with the business/reference specification (gross versus net denominator and reserve treatment).
6. Document repeatable monthly operating steps and validation checks.
