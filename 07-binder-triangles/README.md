# Project 07 — Binder Development Triangles

![PPP Travel & PA development triangle](images/Triangles%20Image.PNG)

[Open the Power BI report file](images/PPP%20Triangles.pbix)

## Objective
Build a SQL-driven binder development dataset and reproduce a Travel & PA development triangle in Power BI, using a binder family with annual Year of Account (YOA) agreements.

## Status (13 December 2026)
- SQL schema and annual binder agreements established.
- Synthetic Travel and PA premium and claims data generated.
- Development month, cumulative premium, cumulative paid claims and month-end reserve calculations completed.
- Premium and claims aggregated independently and joined at a common grain.
- Wide triangle output produced and validated.
- Power BI Matrix built with DevelopmentMonth down rows, YOA across columns and five metrics nested under each YOA.
- Report title and valuation subtitle added.
- Metric-specific background colours applied through conditional formatting using a DAX colour measure.
- PBIX saved locally as **PPP Triangles.pbix**.
- Next: test monthly refresh, new binder onboarding and dynamic YOA handling; confirm loss-ratio business definition.

## Data model and grain
| Object | Grain |
|---|---|
| Binder_family | One row per binder family |
| Binder_Agreement | One row per binder family / YOA |
| Premium_Bdx | Agreement + ProductClass + ReportingMonth |
| Claims_Bdx | Agreement + ProductClass + ReportingMonth |
| vw_premium_claims_triangle | Agreement + ReportingMonth |

Travel and PA are retained in the fact tables but aggregated to agreement/month for the overall binder triangle. Premium and claims are aggregated separately before joining to avoid many-to-many row multiplication.

## Calculation rules
- DevelopmentMonth = whole months from 1 January of the YOA to ReportingMonth, plus 1.
- GrossPremium and NetPremium are monthly movements and are cumulatively summed.
- PaidClaims are monthly movements and are cumulatively summed.
- OutstandingReserves are month-end balances and are not cumulatively summed.
- Current illustrative LossRatio = (CumulativePaidClaims + OutstandingReserves) / CumulativeGrossPremium * 100. Confirm the business definition and denominator before production use.

## Synthetic dataset
- 360 Premium_Bdx rows and 360 Claims_Bdx rows.
- Travel and PA.
- YOA 2021: 60 months; 2022: 48; 2023: 36; 2024: 24; 2025: 12.
- Valuation cut-off: 31 December 2025; 2026 agreement has no triangle data.
- All amounts are fictional GBP values.
- Run the data generator once against empty fact tables; it does not delete existing records.

## Power BI presentation
- Report title: **PPP Travel & PA — Premium and Claims Development Triangle**.
- Subtitle identifies binder, valuation date (31 December 2025) and currency (GBP).
- Matrix: DevelopmentMonth in Rows; YOA then Metric in Columns; Sum of Value in Values.
- Metrics: Gross Premium, Net Premium, Paid Claims, Reserves and LR%.
- Conditional formatting uses a DAX measure named Metric Colour to assign a subtle background colour by Metric.
- PBIX working file is saved locally as PPP Triangles.pbix.

## Monthly refresh and scalability — next validation
### Adding a reporting month to an existing YOA
Expected process:
1. Load the new monthly premium and claims records into the fact tables.
2. Run staging and data-quality validation before loading accepted records.
3. Check uniqueness at BinderAgreementID + ProductClass + ReportingMonth.
4. Refresh the SQL views.
5. Refresh the Power BI model and validate the latest development month.

The cumulative window calculations should extend automatically when new monthly rows are inserted, provided the views do not impose a fixed reporting-month limit. This still needs a practical end-to-end test.

### Adding a new binder
1. Create the Binder_family row if this is a genuinely new family.
2. Create the annual Binder_Agreement row for the relevant YOA, including its UMR and AgreementNumber.
3. Load monthly premium and claims rows against the new BinderAgreementID.
4. Refresh the views and Power BI; validate that the new agreement appears.

### Important design limitation to test
The current wide triangle/pivot has explicit YOA columns for 2021–2025. Monthly additions to those existing YOA agreements should not require new YOA columns, but adding a new YOA may require changes to the hard-coded SQL pivot and potentially the Power BI model. The long-format development view is the better foundation for a genuinely dynamic YOA layout. Test this before describing the solution as fully dynamic.

## Open business definition
The current illustrative LossRatio is (CumulativePaidClaims + OutstandingReserves) / CumulativeGrossPremium * 100. Confirm whether the business expects gross or net premium, and whether the reserve basis and valuation convention match the reference triangle. Do not treat the current formula as production-approved.

## Files
- sql/01_schema_setup.sql
- sql/02_synthetic_data.sql
- sql/03_development_and_triangle.sql
- docs/POWER_BI_BUILD_NOTES.md
- docs/PROJECT_LOG.md
- docs/MONTHLY_REFRESH_PLAN.md

Reference: Binder 285 Stats Triangle, Travel & PA, figures up to 28 February 2025. Synthetic values are for learning and do not reproduce the reference figures.
