/* Project 07 - Binder Triangles | MySQL 8.0+
   Grain: one row per BinderAgreementID + ReportingMonth.
   Aggregate Travel and PA independently before joining facts.
   Premium and PaidClaims are movements; reserves are month-end balances.
   Current LossRatio is illustrative: (cumulative paid + reserve) / cumulative gross premium.
   Confirm the business definition/denominator before production use. */
USE Binder_triangles;
CREATE OR REPLACE VIEW vw_premium_claims_triangle AS
WITH PremiumDevelopment AS (
  SELECT ba.BinderAgreementID, ba.AgreementNumber, ba.YOA, pb.ReportingMonth,
    TIMESTAMPDIFF(MONTH,MAKEDATE(ba.YOA,1),pb.ReportingMonth)+1 AS DevelopmentMonth,
    SUM(pb.GrossPremium) AS GrossPremium, SUM(pb.NetPremium) AS NetPremium
  FROM Premium_Bdx pb
  INNER JOIN Binder_Agreement ba ON pb.BinderAgreementID=ba.BinderAgreementID
  GROUP BY ba.BinderAgreementID,ba.AgreementNumber,ba.YOA,pb.ReportingMonth
),
PremiumCumulative AS (
  SELECT *,
    SUM(GrossPremium) OVER (PARTITION BY BinderAgreementID ORDER BY DevelopmentMonth ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS CumulativeGrossPremium,
    SUM(NetPremium) OVER (PARTITION BY BinderAgreementID ORDER BY DevelopmentMonth ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS CumulativeNetPremium
  FROM PremiumDevelopment
),
ClaimsDevelopment AS (
  SELECT ba.BinderAgreementID,ba.AgreementNumber,ba.YOA,cb.ReportingMonth,
    TIMESTAMPDIFF(MONTH,MAKEDATE(ba.YOA,1),cb.ReportingMonth)+1 AS DevelopmentMonth,
    SUM(cb.PaidClaims) AS PaidClaims,SUM(cb.OutstandingReserves) AS OutstandingReserves
  FROM Claims_Bdx cb
  INNER JOIN Binder_Agreement ba ON cb.BinderAgreementID=ba.BinderAgreementID
  GROUP BY ba.BinderAgreementID,ba.AgreementNumber,ba.YOA,cb.ReportingMonth
),
ClaimsCumulative AS (
  SELECT *,
    SUM(PaidClaims) OVER (PARTITION BY BinderAgreementID ORDER BY DevelopmentMonth ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS CumulativePaidClaims
  FROM ClaimsDevelopment
),
BinderDevelopment AS (
  SELECT p.BinderAgreementID,p.AgreementNumber,p.YOA,p.ReportingMonth,p.DevelopmentMonth,
    p.CumulativeGrossPremium,p.CumulativeNetPremium,c.CumulativePaidClaims,c.OutstandingReserves
  FROM PremiumCumulative p
  INNER JOIN ClaimsCumulative c
    ON p.BinderAgreementID=c.BinderAgreementID AND p.ReportingMonth=c.ReportingMonth
)
SELECT *,ROUND((CumulativePaidClaims+OutstandingReserves)/NULLIF(CumulativeGrossPremium,0)*100,2) AS LossRatio
FROM BinderDevelopment;

/* Wide triangle: conditional aggregation turns YOA rows into measure columns. */
SELECT DevelopmentMonth,
  SUM(CASE WHEN YOA=2021 THEN CumulativeGrossPremium END) AS CumulativeGrossPremium_YOA_2021,
  SUM(CASE WHEN YOA=2021 THEN CumulativeNetPremium END) AS CumulativeNetPremium_YOA_2021,
  SUM(CASE WHEN YOA=2021 THEN CumulativePaidClaims END) AS CumulativePaidClaims_YOA_2021,
  SUM(CASE WHEN YOA=2021 THEN OutstandingReserves END) AS OutstandingReserves_YOA_2021,
  SUM(CASE WHEN YOA=2021 THEN LossRatio END) AS LossRatio_YOA_2021,
  SUM(CASE WHEN YOA=2022 THEN CumulativeGrossPremium END) AS CumulativeGrossPremium_YOA_2022,
  SUM(CASE WHEN YOA=2022 THEN CumulativeNetPremium END) AS CumulativeNetPremium_YOA_2022,
  SUM(CASE WHEN YOA=2022 THEN CumulativePaidClaims END) AS CumulativePaidClaims_YOA_2022,
  SUM(CASE WHEN YOA=2022 THEN OutstandingReserves END) AS OutstandingReserves_YOA_2022,
  SUM(CASE WHEN YOA=2022 THEN LossRatio END) AS LossRatio_YOA_2022,
  SUM(CASE WHEN YOA=2023 THEN CumulativeGrossPremium END) AS CumulativeGrossPremium_YOA_2023,
  SUM(CASE WHEN YOA=2023 THEN CumulativeNetPremium END) AS CumulativeNetPremium_YOA_2023,
  SUM(CASE WHEN YOA=2023 THEN CumulativePaidClaims END) AS CumulativePaidClaims_YOA_2023,
  SUM(CASE WHEN YOA=2023 THEN OutstandingReserves END) AS OutstandingReserves_YOA_2023,
  SUM(CASE WHEN YOA=2023 THEN LossRatio END) AS LossRatio_YOA_2023,
  SUM(CASE WHEN YOA=2024 THEN CumulativeGrossPremium END) AS CumulativeGrossPremium_YOA_2024,
  SUM(CASE WHEN YOA=2024 THEN CumulativeNetPremium END) AS CumulativeNetPremium_YOA_2024,
  SUM(CASE WHEN YOA=2024 THEN CumulativePaidClaims END) AS CumulativePaidClaims_YOA_2024,
  SUM(CASE WHEN YOA=2024 THEN OutstandingReserves END) AS OutstandingReserves_YOA_2024,
  SUM(CASE WHEN YOA=2024 THEN LossRatio END) AS LossRatio_YOA_2024,
  SUM(CASE WHEN YOA=2025 THEN CumulativeGrossPremium END) AS CumulativeGrossPremium_YOA_2025,
  SUM(CASE WHEN YOA=2025 THEN CumulativeNetPremium END) AS CumulativeNetPremium_YOA_2025,
  SUM(CASE WHEN YOA=2025 THEN CumulativePaidClaims END) AS CumulativePaidClaims_YOA_2025,
  SUM(CASE WHEN YOA=2025 THEN OutstandingReserves END) AS OutstandingReserves_YOA_2025,
  SUM(CASE WHEN YOA=2025 THEN LossRatio END) AS LossRatio_YOA_2025
FROM vw_premium_claims_triangle
GROUP BY DevelopmentMonth ORDER BY DevelopmentMonth;

/* Expected: 180 rows in the long view; 60 rows in the wide triangle. */
SELECT COUNT(*) AS DevelopmentRows FROM vw_premium_claims_triangle;
SELECT YOA,COUNT(*) AS DevelopmentMonths,MIN(DevelopmentMonth) AS FirstMonth,MAX(DevelopmentMonth) AS LastMonth
FROM vw_premium_claims_triangle GROUP BY YOA ORDER BY YOA;
