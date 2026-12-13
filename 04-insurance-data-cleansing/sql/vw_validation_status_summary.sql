CREATE OR REPLACE VIEW vw_validation_status_summary AS

SELECT
    PipelineRunID,
    'SourceSystem' AS ValidationField,
    SourceSystemStatus AS ValidationStatus,
    COUNT(*) AS RecordCount
FROM data_validation_results
GROUP BY PipelineRunID, SourceSystemStatus

UNION ALL

SELECT
    PipelineRunID,
    'SourcePolicy' AS ValidationField,
    SourcePolicyStatus AS ValidationStatus,
    COUNT(*) AS RecordCount
FROM data_validation_results
GROUP BY PipelineRunID, SourcePolicyStatus

Union all

SELECT
    PipelineRunID,
    'PolicyReference' AS ValidationField,
    PolicyReferenceStatus AS ValidationStatus,
    COUNT(*) AS RecordCount
FROM data_validation_results
GROUP BY PipelineRunID, PolicyReferenceStatus

Union all

SELECT
    PipelineRunID,
    'BrokerName' AS ValidationField,
    BrokerNameStatus AS ValidationStatus,
    COUNT(*) AS RecordCount
FROM data_validation_results
GROUP BY PipelineRunID, BrokerNameStatus

Union all

SELECT
    PipelineRunID,
    'InsuredName' AS ValidationField,
    InsuredNameStatus AS ValidationStatus,
    COUNT(*) AS RecordCount
FROM data_validation_results
GROUP BY PipelineRunID, InsuredNameStatus

Union all

SELECT
    PipelineRunID,
    'PolicyStatus' AS ValidationField,
    PolicyStatus AS ValidationStatus,
    COUNT(*) AS RecordCount
FROM data_validation_results
GROUP BY PipelineRunID, PolicyStatus

Union all

SELECT
    PipelineRunID,
    'InceptionDate' AS ValidationField,
    InceptionDateStatus AS ValidationStatus,
    COUNT(*) AS RecordCount
FROM data_validation_results
GROUP BY PipelineRunID, InceptionDateStatus

Union all

SELECT
    PipelineRunID,
    'ExpiryDate' AS ValidationField,
    ExpiryDateStatus AS ValidationStatus,
    COUNT(*) AS RecordCount
FROM data_validation_results
GROUP BY PipelineRunID, ExpiryDateStatus

Union all

SELECT
    PipelineRunID,
    'WrittenPremium' AS ValidationField,
    WrittenPremiumStatus AS ValidationStatus,
    COUNT(*) AS RecordCount
FROM data_validation_results
GROUP BY PipelineRunID, WrittenPremiumStatus

Union all

SELECT
    PipelineRunID,
    'CurrencyCode' AS ValidationField,
    CurrencyCodeStatus AS ValidationStatus,
    COUNT(*) AS RecordCount
FROM data_validation_results
GROUP BY PipelineRunID, CurrencyCodeStatus

Union all

SELECT
    PipelineRunID,
    'CommissionPct' AS ValidationField,
    CommissionPctStatus AS ValidationStatus,
    COUNT(*) AS RecordCount
FROM data_validation_results
GROUP BY PipelineRunID, CommissionPctStatus

Union all

SELECT
    PipelineRunID,
    'ReportingYear' AS ValidationField,
    ReportingYearStatus AS ValidationStatus,
    COUNT(*) AS RecordCount
FROM data_validation_results
GROUP BY PipelineRunID, ReportingYearStatus

Union all

SELECT
    PipelineRunID,
    'Country' AS ValidationField,
    CountryStatus AS ValidationStatus,
    COUNT(*) AS RecordCount
FROM data_validation_results
GROUP BY PipelineRunID, CountryStatus;
