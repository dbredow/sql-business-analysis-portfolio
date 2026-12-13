create view vw_table_pass_fail as 
	select
		case when ValidSourcesystem = 100 then 'Pass' else 'Fail' end as SourceSystem,
        case when ValidSourcePolicyStatus = 100 then 'Pass' else 'Fail' end as SourcePolicyStatus,
        case when ValiPolicyReferenceStatus = 100 then 'Pass' else 'Fail' end as PolicyReference,
        case when ValidBrokerNameStatus = 100 then 'Pass' else 'Fail' end as BrokerName,
        case when ValidInsuredNameStatus = 100 then 'Pass' else 'Fail' end as InsuredName,
        case when ValidPolicyStatus = 100 then 'Pass' else 'Fail' end as PolicyStatus,
        case when ValidInceptionDateStatus = 100 then 'Pass' else 'Fail' end as Inceptiondate,
        case when ValidExpiryDateStatus = 100 then 'Pass' else 'Fail' end as Expirydate,
        case when ValidWrittenPremiumStatus = 100 then 'Pass' else 'Fail' end as WrittenPremium,
        case when ValidCurrencyCodeStatus = 100 then 'Pass' else 'Fail' end as CurrencyCode,
        case when ValidCommissionPctStatus = 100 then 'Pass' else 'Fail' end as CommissionPct,
        case when ValidReportingYearStatus = 100 then 'Pass' else 'Fail' end as ReportingYear,
        case when ValidCountryStatus = 100 then 'Pass' else 'Fail' end as Country
from valid_exception
