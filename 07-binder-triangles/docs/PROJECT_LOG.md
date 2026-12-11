# Project 07 development log

- Binder family is the stable grouping; each YOA has its own annual Binder_Agreement, UMR and AgreementNumber.
- Source fact grain: BinderAgreementID + ProductClass + ReportingMonth.
- ProductClass: Travel or PA.
- Development view grain: BinderAgreementID + ReportingMonth, combining Travel and PA after separate aggregation.
- Valuation cut-off: 31 December 2025.
- Synthetic coverage: YOA 2021=60 months; 2022=48; 2023=36; 2024=24; 2025=12.
- Premium and paid claims are monthly movements; outstanding reserves are month-end balances.
- DevelopmentMonth is months from 1 January of YOA to ReportingMonth, plus one.
- Window functions calculate cumulative gross premium, cumulative net premium and cumulative paid claims by agreement.
- Premium and claims are joined only after independent aggregation to avoid many-to-many multiplication.
- Current illustrative LossRatio = (CumulativePaidClaims + OutstandingReserves) / CumulativeGrossPremium * 100. Confirm business definition and denominator before production use.
- Validation: 360 premium rows; 360 claims rows; 180 development-view rows; 60 wide-triangle rows. YOA 2021 ends at development month 60; YOA 2025 ends at month 12; unavailable periods are NULL.
- Power BI: wide output loaded. Next: unpivot or use long view, then Matrix with DevelopmentMonth rows, YOA columns and five measures.
