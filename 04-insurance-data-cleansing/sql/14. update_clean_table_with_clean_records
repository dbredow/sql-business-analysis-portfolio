start transaction;

insert into clean_policy_data (
	RawRecordid,
    SourceSystem,
    SourcePolicyID,
    PolicyReference,
    BrokerName,
    InsuredName,
    PolicyStatus,
    InceptionDate,
    ExpiryDate,
    WrittenPremium,
    CurrencyCode,
    CommissionPct,
    ReportingYear,
    Country,
    ImportBatchID,
    ImportedAt
)
select
	s.RawRecordiD,
    s.SourceSystem,
    s.SourcePolicyID,
    s.PolicyReference,
    s.BrokerName,
    s.InsuredName,
    s.PolicyStatus,
    s.InceptionDateRawNew,
	s.ExpiryDateRawNew,
    cast(s.WrittenPremiumRaw as decimal (15,2)),
    s.CurrencyCodeRaw,
    cast(s.CommissionPctRaw as decimal (15,2)),
    cast(s.ReportingYearRaw as unsigned),
    trim(s.CountryRaw),
    cast(s.ImportBatchID as char(30)),
    Now()

from staging_policy_data s 
inner join data_validation_results v
on s.RawRecordID = v.RawRecordID

where PipelineRunID = 1
AND V.SourceSystemStatus = 'Valid'
AND V.SourcePolicyStatus = 'Valid'
AND V.PolicyReferenceStatus = 'Valid'
AND V.BrokerNameStatus = 'Valid'
AND V.InsuredNameStatus = 'Valid'
AND V.PolicyStatus = 'Valid'
AND V.InceptionDateStatus = 'Valid'
AND V.ExpiryDateStatus = 'Valid'
AND V.WrittenPremiumStatus = 'Valid'
AND V.CurrencyCodeStatus = 'Valid'
AND V.CommissionPctStatus = 'Valid'
AND V.ReportingYearStatus = 'Valid'
AND V.CountryStatus = 'Valid'

and not exists
	(
		select 1
        from clean_policy_data c
        where c.rawrecordid = s.rawrecordid);

select row_count() as instertedRecords;
