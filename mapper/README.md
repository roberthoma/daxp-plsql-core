# Reference mapper

PL/SQL port of `org.daxprotocol.core.mapper.DaxReferenceMapper`.

Run in SQL*Plus, SQLcl, or SQL Developer script mode, in this order:

```sql
@dax_reference_mapper_pks.sql
@dax_reference_mapper_pkb.sql
SET SERVEROUTPUT ON
@dax_reference_mapper_test.sql
```

Usage:

```sql
DECLARE
    l_mapper dax_reference_mapper.mapper_t;
    l_id PLS_INTEGER;
BEGIN
    dax_reference_mapper.initialize(l_mapper, 101);
    dax_reference_mapper.registerPredefined(l_mapper, 'FIX', 1);
    l_id := dax_reference_mapper.getReferenceId(l_mapper, 'CRM'); -- 101
    DBMS_OUTPUT.PUT_LINE(dax_reference_mapper.getReference(l_mapper, l_id));
END;
/
```

Each `mapper_t` record represents one Java mapper instance. A fresh record starts
at ID 1; `initialize` sets a custom start and clears all mappings. Keep records in
caller package state for session lifetime, or in a local block for block lifetime.
Mappings are in-memory and are not shared between Oracle sessions; there is no
cross-session equivalent of Java's concurrent map or atomic counter.

Java generic references become VARCHAR2 values (maximum 32767 bytes). Oracle
considers empty strings NULL, so neither is a valid reference. Keep NLS_SORT and
NLS_COMP fixed at BINARY while using these string-indexed associative arrays to
preserve Java's case-sensitive string identity.

The record registration overload validates ID < begin_id; the string/ID overload
matches Java's unrestricted put behavior, including replacement and stale reverse
entries on collisions. Mapping copies are independent. IDs wrap as Java signed
32-bit integers do. Record and BOOLEAN APIs are intended for PL/SQL callers.

The smoke test must be run on Oracle; generation alone does not validate compilation.
