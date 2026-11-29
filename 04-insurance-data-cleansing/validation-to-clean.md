# Moving Validated Data from Staging to Clean

## 1. Overview

This document explains the process used to move validated policy records from `staging_policy_data` into `clean_policy_data`.

The objective is to ensure that only records which have successfully passed every validation check are transferred into the trusted dataset used for downstream reporting and analysis.

The process forms part of the wider data pipeline:

**Raw → Staging → Validation → Clean**

Each stage has a distinct responsibility:

- **Raw:** Retains the original imported source data.
- **Staging:** Holds data prepared for standardisation and validation.
- **Validation:** Records the outcome of individual data-quality checks.
- **Clean:** Stores fully validated records using appropriate database datatypes.

## 2. Validation requirements

The `data_validation_results` table stores one validation record per policy per pipeline run.

Each record contains 13 individual validation statuses:

| Field | Validation purpose |
|---|---|
| SourceSystemStatus | Checks source-system information |
| SourcePolicyStatus | Checks source policy identifier |
| PolicyReferenceStatus | Checks policy reference |
| BrokerNameStatus | Checks broker information |
| InsuredNameStatus | Checks insured information |
| PolicyStatus | Checks policy status |
| InceptionDateStatus | Checks inception date |
| ExpiryDateStatus | Checks expiry date |
| WrittenPremiumStatus | Checks written premium |
| CurrencyCodeStatus | Checks currency |
| CommissionPctStatus | Checks commission percentage |
| ReportingYearStatus | Checks reporting year |
| CountryStatus | Checks country information |

A record is eligible for transfer only when **all 13 statuses equal `Valid`**.

A record with even one exception is excluded from the Clean dataset.

## 3. Identifying eligible records

The process joins staging data to the validation results using `RawRecordID`.

The query also filters by `PipelineRunID`, ensuring that the correct validation run is being processed.

```sql
SELECT
    S.RawRecordID,
    S.PolicyReference,
    S.BrokerName,
    S.InsuredName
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
  AND V.CountryStatus = 'Valid';
```

This SELECT query is used to inspect the eligible records before any data is inserted.

## 4. Datatype conversion

The staging table retains several source values as text because the original data may arrive in inconsistent formats.

The Clean table uses appropriate datatypes for reporting and analysis.

The transfer therefore includes explicit datatype conversions.

| Staging field | Clean field | Conversion |
|---|---|---|
| InceptionDateRawNew | InceptionDate | DATE |
| ExpiryDateRawNew | ExpiryDate | DATE |
| WrittenPremiumRaw | WrittenPremium | DECIMAL(15,2) |
| CommissionPctRaw | CommissionPct | DECIMAL(5,2) |
| ReportingYearRaw | ReportingYear | SMALLINT |
| ImportBatchID | ImportBatchID | CHAR(30) |
| CountryRaw | Country | TRIM whitespace |
| CurrencyCodeRaw | CurrencyCode | VARCHAR(3) |

Other fields are transferred directly, subject to the validation and destination-column constraints.

Zero commission values are retained as valid values. They are not converted to NULL or replaced by a default.

## 5. Loading records into Clean

Once the eligible records have been identified and the conversions checked, the records can be inserted into `clean_policy_data`.

The INSERT process:

1. Selects records from the relevant pipeline run.
2. Requires all 13 validation statuses to be `Valid`.
3. Converts text-based values into the destination datatypes.
4. Prevents records already present in Clean from being inserted again.

The `NOT EXISTS` condition provides duplicate protection using `RawRecordID`.

```sql
INSERT INTO clean_policy_data
(
    RawRecordID,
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
SELECT
    S.RawRecordID,
    S.SourceSystem,
    S.SourcePolicyID,
    S.PolicyReference,
    S.BrokerName,
    S.InsuredName,
    S.PolicyStatus,
    S.InceptionDateRawNew,
    S.ExpiryDateRawNew,
    CAST(S.WrittenPremiumRaw AS DECIMAL(15,2)),
    TRIM(S.CurrencyCodeRaw),
    CAST(S.CommissionPctRaw AS DECIMAL(5,2)),
    CAST(S.ReportingYearRaw AS UNSIGNED),
    TRIM(S.CountryRaw),
    CAST(S.ImportBatchID AS CHAR(30)),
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
  AND NOT EXISTS
  (
      SELECT 1
      FROM clean_policy_data C
      WHERE C.RawRecordID = S.RawRecordID
  );
```

*Note: The PipelineRunID is deliberately specified so that only records validated during the intended run are considered.*

## 6. Reconciliation and verification

A successful INSERT does not, by itself, demonstrate that the pipeline has processed every eligible record correctly.

A reconciliation check compares the validation results against the records now held in Clean.

The expected outcome for Pipeline Run 1 was:

| Measure | Expected result |
|---|---:|
| Total validated records | 100 |
| Fully valid records | 45 |
| Records loaded into Clean | 45 |
| Records excluded from Clean | 55 |

The reconciliation should confirm that all 45 fully valid records have corresponding records in Clean.

This provides an auditable check between the validation and loading stages.

## 7. Data-quality observations

The initial load also highlighted the importance of distinguishing between validation and standardisation.

For example, country values included inconsistent capitalisation, such as `united kingdom` and `United Kingdom`.

These values passed the current validation rules. Trimming whitespace does not standardise capitalisation.

This is a potential enhancement for a future standardisation stage, rather than silently changing the source values during the initial Clean load.

## 8. Design principles

The process follows several important principles:

- Raw source data remains unchanged.
- Only fully validated records enter Clean.
- Validation is tied to a specific pipeline run.
- Datatype conversions are explicit.
- Valid zero values are preserved.
- Duplicate records are prevented using the source record identifier.
- Reconciliation is performed after loading.

## 9. Outcome

The first execution of this process successfully transferred 45 fully validated policy records from Staging into Clean.

The remaining 55 records were excluded because they did not satisfy every validation requirement.

This establishes the foundation for a trusted policy dataset that can subsequently support SQL reporting, business analysis and Power BI dashboards.
