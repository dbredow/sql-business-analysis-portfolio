# Use Case 02 — Date Standardisation and Ambiguity Handling

## Objective

Investigate inconsistent policy inception-date values received from multiple source systems and design a controlled approach to parse them into a consistent MySQL `DATE` value.

The reporting presentation standard is **DD/MM/YYYY**. This is a display convention; it does not, by itself, establish how an incoming text value should be interpreted.

The use case demonstrates data profiling, pattern recognition, source analysis, conditional logic, date parsing and exception design. It also shows why a technically plausible conversion must not be applied until the business meaning of the source value is understood.

## Scope and status

- Dataset: 100 synthetic policy records.
- Field investigated so far: `InceptionDateRaw`.
- Source systems: `SystemA` and `SystemB`.
- Work completed: exploratory profiling of slash-separated numeric dates.
- Work not yet completed: approved source-date conventions, final parsing implementation, full calendar validation, expiry-date conversion and whole-policy validation.

The original raw values remain unchanged. Investigation and transformations take place in the staging layer.

## Observed date patterns

The staging data contains multiple representations, including:

| Pattern | Example | Potential parsing format |
|---|---|---|
| Year first, slash separated | `2026/01/15` | `%Y/%m/%d` |
| Year first, hyphen separated | `2026-02-05` | `%Y-%m-%d` |
| Day first, numeric hyphens | `22-01-2026` | `%d-%m-%Y` |
| Numeric slash separated | `18/01/2026` | Could be `%d/%m/%Y` or `%m/%d/%Y` |
| Day, abbreviated month, year | `22-Jan-2026` | `%d-%b-%Y` |
| Day, abbreviated month, year with slashes | `22/Jan/2026` | `%d/%b/%Y` |

The same visual pattern can have different meanings. For example, `08/01/2026` could mean 8 January or 1 August. A regular expression can recognise the shape of the string, but cannot resolve that ambiguity.

## Investigating country and source-system relationships

An initial hypothesis was that `CountryRaw` might indicate whether a date was UK- or US-formatted. Profiling showed that this field represents the **country where the insured risk is located**, not the territory or locale of the system that created the date.

Both `SystemA` and `SystemB` contain records associated with the same range of risk locations:

- Canada
- France
- Germany
- United Kingdom
- United States
- Unknown

Therefore, risk location is not a reliable basis for interpreting the date convention. A policy covering a risk in one country may still have been entered or exported by a system using another date convention.

The source-system hypothesis was also tested. The slash-date profile below shows both UK-shaped and US-shaped values in each system. Consequently, `SourceSystem` alone does not establish a single convention for every record.

## Slash-date profiling

The first profiling step selected values matching this structural pattern:

```regex
^[0-9]{2}/[0-9]{2}/[0-9]{4}$
```

The date was split into components with `SUBSTRING_INDEX()`. `CAST(... AS UNSIGNED)` was then used to compare the extracted components numerically.

For a valid date with this structure:

- If the first component is greater than 12, it cannot be a month; the value is UK-shaped (DD/MM/YYYY).
- If the second component is greater than 12 and the first component is between 1 and 12, it is US-shaped (MM/DD/YYYY).
- If both components are 12 or below, the value is ambiguous from the string alone.
- Values with impossible component ranges must be treated as invalid, not forced into either convention.

The profile produced the following results:

| Source system | UK-shaped | US-shaped | Ambiguous | Total |
|---|---:|---:|---:|---:|
| SystemA | 5 | 5 | 8 | 18 |
| SystemB | 6 | 5 | 6 | 17 |
| **Total** | **11** | **10** | **14** | **35** |

These counts cover only the 35 records matching the slash-separated numeric pattern. They are not counts for every inception-date value in the 100-row dataset.

The labels UK-shaped and US-shaped describe what can be inferred from an individual value's components. They do not prove the documented convention of the source system or replace an approved source-data rule.

## SQL techniques explored

The profiling exercise used:

- `REGEXP` to identify string patterns.
- `TRIM()` to remove leading and trailing whitespace before testing or parsing.
- `SUBSTRING_INDEX()` to split slash-separated values into components.
- `CAST(... AS UNSIGNED)` to compare numeric components.
- `CASE` to classify records as UK-shaped, US-shaped or ambiguous.
- Common Table Expressions (CTEs) to separate component extraction, classification and aggregation.
- `STR_TO_DATE()` to parse recognised input formats into MySQL date values.

An important learning point was that two `CASE` branches with the same regular expression cannot distinguish UK and US slash dates. The first matching branch wins. The date convention must be established independently before choosing `%d/%m/%Y` or `%m/%d/%Y`.

## Controlled parsing design

For unambiguous patterns, a `CASE` expression can select the appropriate `STR_TO_DATE()` format. For ambiguous numeric dates, parsing must depend on reliable, approved source metadata rather than risk country or an unsupported assumption about the source system.

The following is an illustrative design pattern. `SourceDateConvention` represents a proposed controlled metadata value; it is **not currently an existing column in the staging table**.

```sql
CASE
    WHEN TRIM(InceptionDateRaw)
         REGEXP '^[0-9]{4}/[0-9]{2}/[0-9]{2}$'
        THEN STR_TO_DATE(TRIM(InceptionDateRaw), '%Y/%m/%d')

    WHEN TRIM(InceptionDateRaw)
         REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
        THEN STR_TO_DATE(TRIM(InceptionDateRaw), '%Y-%m-%d')

    WHEN TRIM(InceptionDateRaw)
         REGEXP '^[0-9]{2}-[A-Za-z]{3}-[0-9]{4}$'
        THEN STR_TO_DATE(TRIM(InceptionDateRaw), '%d-%b-%Y')

    WHEN TRIM(InceptionDateRaw)
         REGEXP '^[0-9]{2}/[0-9]{2}/[0-9]{4}$'
         AND SourceDateConvention = 'UK'
        THEN STR_TO_DATE(TRIM(InceptionDateRaw), '%d/%m/%Y')

    WHEN TRIM(InceptionDateRaw)
         REGEXP '^[0-9]{2}/[0-9]{2}/[0-9]{4}$'
         AND SourceDateConvention = 'US'
        THEN STR_TO_DATE(TRIM(InceptionDateRaw), '%m/%d/%Y')

    ELSE NULL
END
```

This is a design illustration, not a completed production transformation. The source-date convention metadata must first be established from reliable source documentation or an approved business decision. A missing or unsupported convention, including an ambiguous value such as `08/01/2026`, must be routed for investigation rather than guessed.

The parsed result should be stored as a proper MySQL `DATE` value. The agreed DD/MM/YYYY presentation can be applied when displaying the value, for example with `DATE_FORMAT(parsed_date, '%d/%m/%Y')`. Presentation formatting should not turn the stored date back into text.

## Validation and exception considerations

Recognising a pattern does not prove that the calendar date exists. For example, `31/04/2026` has a day-first numeric shape but is not a valid calendar date. Similarly, component checks must reject zero or out-of-range month/day values rather than classifying them as UK or US.

The final implementation must separately identify:

- Missing or whitespace-only date values.
- Recognised and successfully parsed dates.
- Unsupported or unrecognised patterns.
- Ambiguous numeric dates without reliable convention metadata.
- Invalid component values and impossible calendar dates.

The exact invalid-date checks must be tested against the MySQL version and SQL mode used by the project. A successful pattern match alone must never be treated as proof of a valid date.

Exceptions should retain the original source value, field name, source record identifier, pipeline run and reason for failure. The raw table remains immutable. Any decision that cannot be derived deterministically from reliable evidence belongs with the appropriate business owner.

## Expiry-date relationship

After inception and expiry values have each been parsed and validated, an additional business validation is required:

```
ExpiryDate > InceptionDate
```

An expiry date that is equal to or earlier than the inception date should be raised as an exception for investigation. This comparison must only be performed once both dates are valid DATE values; comparing unparsed text would be unreliable.

## Key findings

1. `CountryRaw` describes risk location and cannot safely determine date locale.
2. Both source systems contain UK-shaped, US-shaped and ambiguous slash dates.
3. `SourceSystem` alone does not currently provide enough evidence to choose a convention for every record.
4. `REGEXP` identifies a pattern; `SUBSTRING_INDEX()` and `CAST()` help profile components; `CASE` classifies outcomes; and `STR_TO_DATE()` parses values only when the correct convention is known.
5. Ambiguous or invalid values must become exceptions. The cleansing process must not invent a business answer.

## Next steps

1. Establish whether reliable source metadata or source documentation can identify the date convention used for each incoming record or batch.
2. Agree how ambiguous dates will be handled when no reliable evidence is available.
3. Complete the inception-date parser and calendar validation in staging.
4. Apply the same profiling and parsing approach to `ExpiryDateRaw`.
5. Validate that expiry is later than inception.
6. Record field-level validation results and exceptions, then reconcile the outcomes for the pipeline run.
7. Only release a policy to the final clean table when all required fields and whole-policy rules have passed.
