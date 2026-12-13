# Monthly reporting and scalability plan

## Objective
Prove that the binder triangle can be updated each month with minimal manual SQL and Power BI maintenance.

## Test A — add a month to an existing YOA
1. Choose an existing BinderAgreementID and the next ReportingMonth.
2. Insert one monthly premium record per ProductClass and one monthly claims record per ProductClass, respecting the source fact grain.
3. Run validation: duplicate key check, missing binder agreement check, date within agreement period, non-negative/valid amounts, and expected ProductClass mapping.
4. Refresh the development and triangle views.
5. Confirm the new DevelopmentMonth appears and cumulative premium/paid claims advance by the new monthly movements.
6. Confirm OutstandingReserves shows the new month-end balance, not a cumulative sum.
7. Refresh Power BI and check the new row appears without changing the Matrix field layout.

Expected outcome: an additional month for an existing YOA should flow through the long-format views and Matrix automatically, assuming no fixed date cutoff is embedded in SQL or Power Query.

## Test B — add a new binder agreement
1. Insert Binder_family if the family does not already exist.
2. Insert Binder_Agreement for the new YOA with UMR, AgreementNumber, inception and expiry dates.
3. Load monthly Premium_Bdx and Claims_Bdx rows for the new BinderAgreementID.
4. Refresh views and Power BI.
5. Reconcile record counts and totals against the source upload.

Expected outcome: the relational model should accept new agreements without changing cumulative calculation logic. Verify that the Power BI model includes the new agreement.

## Dynamic YOA issue
The existing wide triangle uses explicit conditional aggregation for YOA 2021–2025. That is a fixed set of output columns. A new YOA is not guaranteed to appear automatically in that wide view. Options:
- Preferred: use a long-format SQL view with fields such as DevelopmentMonth, YOA, Metric and Value; let the Power BI Matrix create YOA columns dynamically.
- Alternative: update the wide SQL pivot whenever a new YOA is introduced.

## Monthly operating checklist
- [ ] Import source bordereaux.
- [ ] Validate mappings, dates, duplicates and amounts.
- [ ] Load accepted records into fact tables.
- [ ] Refresh SQL views.
- [ ] Refresh Power BI.
- [ ] Check latest reporting month and DevelopmentMonth.
- [ ] Reconcile premium and claims totals to source.
- [ ] Review reserve movements and loss ratio.
- [ ] Record exceptions and sign off the reporting run.

## Outstanding business decision
Confirm the LossRatio definition: gross or net premium denominator, paid plus outstanding reserve treatment, and the reference valuation convention. The current formula is illustrative only.
