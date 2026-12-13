Create view vw_premium_claims_triangle as
with PremiumDevelopment as (
select
	ba.BinderAgreementID,
    ba.AgreementNumber,
    ba.YOA,
    pb.ReportingMonth,
    makedate(ba.YOA,1)as YOAStartDate,
    timestampdiff(month, makedate(ba.YOA,1), pb.ReportingMonth) +1 as DevelopmentMonth,
    sum(pb.GrossPremium) as GrossPremium,
    sum(pb.NetPremium) as NetPremium
    
from premium_bdx pb
left join binder_agreement ba
on pb.BinderAgreementID = ba.BinderAgreementID
Group By	
	ba.AgreementNumber,
    ba.YOA,
    pb.ReportingMonth,
	ba.BinderAgreementID
    
),

PremiumCumulative AS
(
    SELECT
        *,
        SUM(GrossPremium) OVER (
            PARTITION BY BinderAgreementID
            ORDER BY DevelopmentMonth
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS CumulativeGrossPremium,

        SUM(NetPremium) OVER (
            PARTITION BY BinderAgreementID
            ORDER BY DevelopmentMonth
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS CumulativeNetPremium

    FROM PremiumDevelopment
),

ClaimsDevelopment as (
select
	ba.BinderAgreementID,
    ba.AgreementNumber,
    ba.YOA,
    cb.ReportingMonth,
    makedate(ba.YOA,1)as YOAStartDate,
    timestampdiff(month, makedate(ba.YOA,1), cb.ReportingMonth) +1 as DevelopmentMonth,
    sum(cb.PaidClaims) as PaidClaims,
    sum(cb.OutstandingReserves) as OutstandingReserves
	
from claims_bdx cb
Inner Join binder_agreement ba
on cb.BinderAgreementID = ba.BinderAgreementID
Group By	
	ba.AgreementNumber,
    ba.YOA,
    cb.ReportingMonth,
	ba.BinderAgreementID),
    
ClaimsCumulative as (
select
	*,
	SUM(PaidClaims) OVER (PARTITION BY BinderAgreementID ORDER BY DevelopmentMonth ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS CumulativePaidClaims
From ClaimsDevelopment

),

BinderDevelopment AS
(
    SELECT
        p.BinderAgreementID,
        p.AgreementNumber,
        p.YOA,
        p.ReportingMonth,
        p.DevelopmentMonth,

        p.CumulativeGrossPremium,
		p.CumulativeNetPremium,
        c.CumulativePaidClaims,
        c.OutstandingReserves

    FROM PremiumCumulative p

    INNER JOIN ClaimsCumulative c
        ON p.BinderAgreementID = c.BinderAgreementID
        AND p.ReportingMonth = c.ReportingMonth
)

SELECT
*,
round((CumulativePaidClaims + OutstandingReserves) / nullif(CumulativeGrossPremium,0) *100,2) as LossRatio
FROM BinderDevelopment
