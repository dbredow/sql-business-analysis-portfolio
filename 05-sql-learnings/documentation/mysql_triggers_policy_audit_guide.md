# Learning Guide: MySQL Triggers for Automatic Policy Auditing

**Library:** Project 05 – SQL Learnings & Reference Library  
**Workstream:** Triggers and audit history  
**Database:** MySQL 8.0+  
**Practice environment:** SQLHammer  
**Example tables:** `policies` and `policy_audit`

## 1. What is a trigger?

A trigger is a database object that runs automatically when a specified event occurs on a table. Unlike a stored procedure, it is not called directly by a user: the database fires it in response to the event for which it was defined.

MySQL supports row triggers for `INSERT`, `UPDATE` and `DELETE`, each of which can run `BEFORE` or `AFTER` the event.

| Trigger timing and event | Typical purpose |
|---|---|
| `BEFORE INSERT` | Check or adjust values before insertion |
| `AFTER INSERT` | Record that a row was inserted |
| `BEFORE UPDATE` | Check or adjust values before a change |
| `AFTER UPDATE` | Record a change after it happened |
| `BEFORE DELETE` | Apply checks before deletion |
| `AFTER DELETE` | Record a deletion |

MySQL triggers are row-level. `FOR EACH ROW` means the trigger body runs once for every affected row.

## 2. Control, stored procedure and trigger

| Feature | Main purpose | How it runs |
|---|---|---|
| Control or constraint | Enforces or checks a rule | As part of the relevant database operation or validation |
| Stored procedure | Runs a defined process | Explicitly called |
| Trigger | Responds automatically to a table event | Fired by the database |

They can complement one another. A foreign key can check that a referenced policy exists; a stored procedure can manage a renewal process; a trigger can create an audit record when a policy is inserted.

Triggers are best kept focused. Larger workflows are often clearer in a stored procedure or application service.

## 3. The audit-table requirement

The exercise requirement is:

**Whenever a policy is inserted into the policies table, automatically create an audit record showing the policy ID, action type and date/time.**

Create the audit table:

```sql
CREATE TABLE policy_audit (
    AuditID INT AUTO_INCREMENT PRIMARY KEY,
    PolicyID INT NOT NULL,
    ActionType VARCHAR(20),
    ActionDate DATETIME
);
```

| Column | Purpose |
|---|---|
| `AuditID` | Unique audit-row identifier, generated automatically |
| `PolicyID` | Identifies the policy involved |
| `ActionType` | Records the event, such as INSERT |
| `ActionDate` | Records when the trigger ran |

This is a small learning example. A production audit design may also need the database user, source process, batch reference, changed values and retention rules.

## 4. Create the AFTER INSERT trigger

```sql
DELIMITER //

CREATE TRIGGER trg_policy_insert
AFTER INSERT ON policies
FOR EACH ROW
BEGIN
    INSERT INTO policy_audit
    (
        PolicyID,
        ActionType,
        ActionDate
    )
    VALUES
    (
        NEW.PolicyID,
        'INSERT',
        NOW()
    );
END //

DELIMITER ;
```

### Read the definition

- `CREATE TRIGGER trg_policy_insert` creates a trigger with this name.
- `AFTER INSERT ON policies` fires it after a row is inserted into `policies`.
- `FOR EACH ROW` executes the body once for each inserted row.
- `BEGIN ... END` encloses the statements in the trigger body.

### What does NEW mean?

In an INSERT trigger, `NEW` refers to the row being inserted. Therefore, `NEW.PolicyID` is the PolicyID value from the new policy row.

For comparison:
- INSERT: `NEW` is available.
- UPDATE: both `OLD` (before the update) and `NEW` (after the update) are available.
- DELETE: `OLD` is available; there is no `NEW` row.

### What does NOW() do?

`NOW()` returns the current date and time, which is written to `ActionDate`.

### Why use DELIMITER?

In a MySQL command-line client, the delimiter is temporarily changed so that semicolons inside the trigger body do not cause the client to submit an incomplete CREATE TRIGGER statement.

Some browser-based SQL tools manage statement boundaries differently and may not accept `DELIMITER` commands. If the tool reports an error at `DELIMITER`, check its instructions; it may require submitting the CREATE TRIGGER statement without the delimiter directives as one statement. This is a client-interface issue, not part of the trigger's business logic.

## 5. Test the trigger

The SQLHammer exercise used these policy columns: `PolicyID`, `BrokerID`, `PolicyStatus`, `AnnualPremium` and `PreviousPolicyID`.

Policy 107 was inserted as a successor to policy 102:

```sql
INSERT INTO policies
(
    PolicyID,
    BrokerID,
    PolicyStatus,
    AnnualPremium,
    PreviousPolicyID
)
VALUES
(
    107,
    1,
    'Active',
    2500.00,
    102
);
```

The `BrokerID` must exist in the practice database. The status shown is the value used in the exercise; use a valid value for the actual table if repeating the test.

Then query the audit table:

```sql
SELECT *
FROM policy_audit
WHERE PolicyID = 107;
```

The observed result was:

| AuditID | PolicyID | ActionType | ActionDate |
|---:|---:|---|---|
| 1 | 107 | INSERT | 2026-12-05 16:22:52 |

This confirms that the trigger fired automatically and wrote an audit row for policy 107.

## 6. How many times does the trigger run?

Because the trigger uses `FOR EACH ROW`, it runs once for every row affected by the INSERT statement. If one INSERT statement inserts five policy rows, the trigger body runs five times and attempts to create five audit rows.

The trigger is associated with a table event, but its body executes at row level.

## 7. What the trigger does not do

This trigger records an INSERT event. It does not:
- Decide whether a policy is a valid business renewal.
- Check whether the predecessor is correct under business rules.
- Replace the foreign key on `PreviousPolicyID`.
- Build or validate the complete renewal chain.
- Automatically audit UPDATE or DELETE events; those require separate triggers.

The foreign key checks referential integrity. The recursive CTE explores the renewal relationships. The trigger records the insert event. Each has a distinct responsibility.

## 8. Transactions and errors

A trigger runs as part of the statement that caused it to fire. If the trigger's insert into the audit table fails, the original policy insert can fail as well, subject to the storage engine and transaction behaviour.

This matters for audit design: the source and audit tables should be designed so the intended atomicity and failure behaviour are understood and tested.

Keep triggers focused and predictable. Multi-step renewals and processes requiring explicit inputs are often easier to understand and test in stored procedures.

## 9. Learning exercises

1. If one INSERT statement adds three policy rows, how many times does this trigger body execute?
2. In this INSERT trigger, what does `NEW.PolicyID` refer to?
3. Does a user call this trigger in the same way as a stored procedure?
4. What would `OLD.PolicyID` represent in an UPDATE trigger?
5. Would this trigger record a policy UPDATE? Why or why not?
6. What is the difference between the foreign key on `PreviousPolicyID` and the audit trigger?
7. Why might a complex renewal workflow belong in a stored procedure rather than a trigger?

## 10. Possible next development

A natural extension is an `AFTER UPDATE` trigger that records a policy change. First define which changes matter and whether the audit should capture:
- The policy ID.
- The old and new values.
- The columns changed.
- The date/time.
- The user or process responsible.

Agree the requirement before choosing the audit-table structure and trigger logic.

## Key takeaway

A trigger is an automatic database response to a table event. In this exercise, an `AFTER INSERT` trigger writes an audit row whenever a policy is inserted. The database performs that work without the user having to call the trigger directly.

---

*Learning note: This article documents the SQLHammer practice exercise. The audit table is deliberately small and should be extended with explicit business and audit requirements before being treated as a production design.*
