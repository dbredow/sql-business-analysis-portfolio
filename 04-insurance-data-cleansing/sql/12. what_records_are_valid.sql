select
	s.rawrecordid,
    s.policyreference,
    s.Brokername,
    s.InsuredName,
    s.PolicyStatus,
    s.InceptionDateRawNew,
	s.ExpiryDateRawNew,
    s.WrittenPremiumRaw,
    s.CurrencyCodeRaw,
    s.CommissionPctRaw,
    s.ReportingYearRaw,
    s.CountryRaw
from staging_policy_data s
Inner Join data_validation_results v
on s.RawRecordID = v.RawRecordID
	where
	v.PipelineRunID = 1
	and SourceSystemStatus = 'Valid' 
    and v.PolicyReferenceStatus = 'Valid' 
    and v.BrokerNameStatus = 'Valid' 
    and v.InsuredNameStatus = 'Valid'
    and v.PolicyStatus = 'Valid'
    and v.InceptionDateStatus = 'Valid'
    and v.ExpiryDateStatus = 'Valid'
    and v.WrittenPremiumStatus = 'Valid'
    and v.CurrencyCodeStatus = 'Valid'
    and v.CommissionPctStatus = 'Valid'
    and v.ReportingYearStatus = 'Valid'
    and v.CountryStatus = 'Valid'
