SELECT
    S.RawRecordID,
    S.SourceSystem,
    S.SourcePolicyID,
    S.PolicyReference,
    S.BrokerName,
    S.InsuredName,
    S.PolicyStatus,

    S.InceptionDateRawNew AS InceptionDate,
    S.ExpiryDateRawNew AS ExpiryDate,

    CAST(S.WrittenPremiumRaw AS DECIMAL(15,2))
        AS WrittenPremium,

    S.CurrencyCodeRaw AS CurrencyCode,

    CAST(S.CommissionPctRaw AS DECIMAL(5,2))
        AS CommissionPct,

    CAST(S.ReportingYearRaw AS UNSIGNED)
        AS ReportingYear,

    TRIM(S.CountryRaw) AS Country,

    CAST(S.ImportBatchID AS CHAR(30))
        AS ImportBatchID,

    S.ImportedAt

FROM staging_policy_data S

INNER JOIN data_validation_results V
    ON S.RawRecordID = V.RawRecordID

WHERE V.PipelineRunID = 1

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

AND NOT EXISTS (
    SELECT 1
    FROM clean_policy_data C
    WHERE C.RawRecordID = S.RawRecordID
);
