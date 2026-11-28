# Pass / Fail Validation Reporting – Power BI

## 1. Purpose

The purpose of the Pass / Fail reporting view is to provide a visual summary of data validation results across the insurance policy dataset.

The report allows users to quickly identify:

- Which validation fields have passed.
- Which validation fields have failed.
- The overall number of successful and unsuccessful validations.
- The proportion of outstanding exceptions.

The reporting layer uses a MySQL view connected to Power BI.

## 2. MySQL View – vw_table_pass_fail

A MySQL view called `vw_table_pass_fail` was created using the `data_validation_results` table.

The view presents the validation results horizontally, with each validation field represented by an individual column.

The output includes the following validation fields:

| Validation field |
|---|
| SourceSystem |
| SourcePolicyStatus |
| PolicyReference |
| BrokerName |
| InsuredName |
| PolicyStatus |
| InceptionDate |
| ExpiryDate |
| WrittenPremium |
| CurrencyCode |
| CommissionPct |
| ReportingYear |
| Country |

Each field returns a result of either:

- `Pass` – the record has successfully passed the relevant validation.
- `Fail` – the record has failed the relevant validation.

The view provides a consolidated reporting output from the validation process.

## 3. Power BI – Importing the MySQL View

The `vw_table_pass_fail` view was imported into Power BI using the MySQL database connector.

Initially, the data was presented horizontally, with all 13 validation fields appearing as separate columns.

Although this structure was suitable for displaying the SQL output, it was not ideal for creating a flexible reporting visual.

A transformation was therefore required.

## 4. Power Query – Unpivot Transformation

The transformation was completed using Power BI's Power Query Editor.

### Transformation steps

1. Opened **Transform Data** in Power BI.
2. Selected the `vw_table_pass_fail` query.
3. Selected all 13 validation field columns.
4. Navigated to **Transform → Unpivot Columns**.
5. Converted the horizontal validation fields into a vertical structure.
6. Renamed the resulting columns:
   - `Attribute` → `Validation Field`
   - `Value` → `Validation Status`
7. Selected **Close & Apply** to load the transformed data into Power BI.

### Before transformation

The original structure contained one row with multiple validation columns.

| SourceSystem | BrokerName | InsuredName | InceptionDate |
|---|---|---|---|
| Pass | Pass | Fail | Fail |

### After transformation

The Unpivot operation converted the columns into individual rows.

| Validation Field | Validation Status |
|---|---|
| SourceSystem | Pass |
| BrokerName | Pass |
| InsuredName | Fail |
| InceptionDate | Fail |

This created a more flexible reporting structure, allowing validation fields to be displayed vertically and used as categories within Power BI visuals.

## 5. Power BI Visualisation

A table visual was created using:

- **Validation Field**
- **Validation Status**

Conditional formatting was applied to the validation status:

| Status | Visual indicator |
|---|---|
| Pass | Green circle |
| Fail | Red indicator |

A pie chart was also introduced to provide a visual comparison of Pass and Fail results.

The report provides both a detailed validation breakdown and an at-a-glance view of data quality.

## 6. DAX Measures

Three DAX measures were created to calculate the overall validation results.

### Total Pass

```dax
Total Pass =
CALCULATE(
    COUNTROWS('vw_table_pass_fail'),
    'vw_table_pass_fail'[Value] = "Pass"
)
```

### Total Fail

```dax
Total Fail =
CALCULATE(
    COUNTROWS('vw_table_pass_fail'),
    'vw_table_pass_fail'[Value] = "Fail"
)
```

### Outstanding Percentage

```dax
Outstanding % =
DIVIDE(
    [Total Fail],
    [Total Pass] + [Total Fail],
    0
)
```

The Outstanding Percentage represents the proportion of validation checks that have failed.

These measures count individual field validations rather than unique policy records.

For example, 100 policies with 13 validation fields could generate up to 1,300 individual validation results.

## 7. Reporting Benefits

The reporting approach provides several benefits:

- Makes validation failures easier to identify.
- Provides a consolidated view of data quality.
- Allows management to compare successful and unsuccessful validations.
- Separates data preparation from report presentation.
- Uses Power Query to reshape the SQL output rather than requiring additional manual data manipulation.
- Provides a reusable structure for future validation reporting.

## 8. Future Development

Potential enhancements include:

- Introducing PipelineRunID filtering to compare individual pipeline runs.
- Showing exception counts by validation field.
- Linking failed validation results to the detailed data quality exceptions table.
- Adding historical comparisons between pipeline runs.
- Tracking exception resolution and outstanding work.

## 9. Conclusion

This exercise demonstrates how MySQL views and Power BI transformations can work together to produce a practical data quality reporting solution.

MySQL provides the consolidated validation output, Power Query reshapes the data using an Unpivot transformation, and Power BI presents the results through tables, charts and DAX measures.

The result is a reusable reporting structure that makes data quality issues visible and easier to investigate.
