/*
Project 07 synthetic dataset generator | MySQL 8.0+
Run once against empty Premium_Bdx and Claims_Bdx tables.
Creates 360 premium and 360 claims rows (Travel + PA).
Premium and PaidClaims are monthly movements; reserves are month-end balances.
All amounts are fictional GBP. Valuation cut-off: 31-Dec-2025.
*/
USE Binder_triangles;
START TRANSACTION;

INSERT INTO Premium_Bdx (BinderAgreementID, ProductClass, ReportingMonth, GrossPremium, NetPremium)
WITH RECURSIVE MonthSequence AS (
  SELECT 1 AS DevelopmentMonth
  UNION ALL SELECT DevelopmentMonth + 1 FROM MonthSequence WHERE DevelopmentMonth < 60
),
ProductList AS (
  SELECT 'Travel' AS ProductClass UNION ALL SELECT 'PA'
),
AgreementMonths AS (
  SELECT A.BinderAgreementID, A.YOA, M.DevelopmentMonth,
    DATE_ADD(MAKEDATE(A.YOA,1), INTERVAL (M.DevelopmentMonth-1) MONTH) AS ReportingMonth
  FROM Binder_Agreement A
  JOIN MonthSequence M ON M.DevelopmentMonth <= (2025-A.YOA+1)*12
  WHERE A.YOA BETWEEN 2021 AND 2025
),
PremiumRows AS (
  SELECT AM.*, P.ProductClass FROM AgreementMonths AM CROSS JOIN ProductList P
)
SELECT BinderAgreementID, ProductClass, ReportingMonth,
  ROUND(CASE WHEN ProductClass='Travel'
    THEN 12000 + (DevelopmentMonth*42) + MOD(DevelopmentMonth*17+YOA,900)
    ELSE 8000 + (DevelopmentMonth*31) + MOD(DevelopmentMonth*11+YOA,650) END,2),
  ROUND((CASE WHEN ProductClass='Travel'
    THEN 12000 + (DevelopmentMonth*42) + MOD(DevelopmentMonth*17+YOA,900)
    ELSE 8000 + (DevelopmentMonth*31) + MOD(DevelopmentMonth*11+YOA,650) END)*0.90,2)
FROM PremiumRows
ORDER BY BinderAgreementID, ReportingMonth, ProductClass;

INSERT INTO Claims_Bdx (BinderAgreementID, ProductClass, ReportingMonth, PaidClaims, OutstandingReserves)
WITH RECURSIVE MonthSequence AS (
  SELECT 1 AS DevelopmentMonth
  UNION ALL SELECT DevelopmentMonth + 1 FROM MonthSequence WHERE DevelopmentMonth < 60
),
ProductList AS (
  SELECT 'Travel' AS ProductClass UNION ALL SELECT 'PA'
),
AgreementMonths AS (
  SELECT A.BinderAgreementID, A.YOA, M.DevelopmentMonth,
    DATE_ADD(MAKEDATE(A.YOA,1), INTERVAL (M.DevelopmentMonth-1) MONTH) AS ReportingMonth
  FROM Binder_Agreement A
  JOIN MonthSequence M ON M.DevelopmentMonth <= (2025-A.YOA+1)*12
  WHERE A.YOA BETWEEN 2021 AND 2025
),
ClaimsRows AS (
  SELECT AM.*, P.ProductClass FROM AgreementMonths AM CROSS JOIN ProductList P
)
SELECT BinderAgreementID, ProductClass, ReportingMonth,
  ROUND(CASE WHEN ProductClass='Travel'
    THEN 1800 + (DevelopmentMonth*37) + MOD(DevelopmentMonth*23+YOA,700)
    ELSE 1200 + (DevelopmentMonth*29) + MOD(DevelopmentMonth*19+YOA,500) END,2),
  ROUND(CASE WHEN ProductClass='Travel'
    THEN 9000 + (DevelopmentMonth*115) + MOD(DevelopmentMonth*31+YOA,1400)
      + CASE WHEN MOD(DevelopmentMonth,6)=0 THEN -900 WHEN MOD(DevelopmentMonth,4)=0 THEN 450 ELSE 0 END
    ELSE 6000 + (DevelopmentMonth*85) + MOD(DevelopmentMonth*29+YOA,1000)
      + CASE WHEN MOD(DevelopmentMonth,6)=0 THEN -600 WHEN MOD(DevelopmentMonth,4)=0 THEN 300 ELSE 0 END
    END,2)
FROM ClaimsRows
ORDER BY BinderAgreementID, ReportingMonth, ProductClass;
COMMIT;

/* Expected totals: 360 rows in each fact table. */
SELECT 'Premium_Bdx' AS TableName, COUNT(*) AS RowCount FROM Premium_Bdx
UNION ALL
SELECT 'Claims_Bdx', COUNT(*) FROM Claims_Bdx;
