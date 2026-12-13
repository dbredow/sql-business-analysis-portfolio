select
	PipelineRunID,
    count(*) as TotalRecords,
    sum(case when SourceSystemStatus = 'Valid' 
    and PolicyReferenceStatus = 'Valid' 
    and BrokerNameStatus = 'Valid' 
    and InsuredNameStatus = 'Valid'
    and PolicyStatus = 'Valid'
    and InceptionDateStatus = 'Valid'
    and ExpiryDateStatus = 'Valid'
    and WrittenPremiumStatus = 'Valid'
    and CurrencyCodeStatus = 'Valid'
    and CommissionPctStatus = 'Valid'
    and ReportingYearStatus = 'Valid'
    and CountryStatus = 'Valid'
		then 1 else 0 end) as FullyValidRecords
from data_validation_results
Group by PipelineRunID
Order by PipelineRunID desc
