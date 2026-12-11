# Project 07 — Binder Development Triangles

## Objective
Build a SQL-driven binder development dataset and reproduce a Travel & PA development triangle in Power BI, using a binder family with annual Year of Account (YOA) agreements.

## Status (11 December 2026)
- SQL schema and annual binder agreements established.
- Synthetic Travel and PA premium and claims data generated.
- Development month, cumulative premium, cumulative paid claims and month-end reserve calculations completed.
- Premium and claims aggregated independently and joined at a common grain.
- Wide triangle output produced and validated.
- Wide output loaded into Power BI.
- Power Query reshape and Matrix visual configuration remain to be completed.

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

## Power BI target
Matrix visual: DevelopmentMonth in Rows, YOA in Columns, and CumulativeGrossPremium, CumulativeNetPremium, CumulativePaidClaims, OutstandingReserves and LossRatio in Values. The wide output is already loaded. For a dynamic Matrix, use the long-format view directly or unpivot the wide columns in Power Query, then split Attribute into Metric and YOA.

## Files
- sql/01_schema_setup.sql
- sql/02_synthetic_data.sql
- sql/03_development_and_triangle.sql
- docs/POWER_BI_BUILD_NOTES.md
- docs/PROJECT_LOG.md

Reference: Binder 285 Stats Triangle, Travel & PA, figures up to 28 February 2025. Synthetic values are for learning and do not reproduce the reference figures.
