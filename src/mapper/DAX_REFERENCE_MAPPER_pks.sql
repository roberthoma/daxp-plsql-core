-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
CREATE OR REPLACE PACKAGE dax_reference_mapper AS
    -- Java T is represented by a case-sensitive VARCHAR2 reference.
    -- Oracle treats an empty string as NULL. IDs use Java's signed int range.
    SUBTYPE reference_t IS VARCHAR2(32767);
    SUBTYPE reference_id_t IS PLS_INTEGER;
    TYPE reference_to_id_t IS TABLE OF reference_id_t INDEX BY VARCHAR2(32767);
    TYPE id_to_reference_t IS TABLE OF reference_t INDEX BY PLS_INTEGER;
    TYPE mapper_t IS RECORD (
        reference_to_id reference_to_id_t,
        id_to_reference id_to_reference_t,
        begin_id reference_id_t := 1,
        next_id reference_id_t := 1
    );
    TYPE predefined_reference_t IS RECORD (
        reference_value reference_t,
        reference_id reference_id_t
    );

    -- Each record is an independent mapper. initialize also resets existing state.
    PROCEDURE initialize(p_mapper OUT mapper_t, p_begin_id reference_id_t DEFAULT 1);
    -- Equivalent to registerPredefined(DaxReference<?>): requires ID < begin_id.
    PROCEDURE registerPredefined(p_mapper IN OUT NOCOPY mapper_t,
                                 p_reference predefined_reference_t);
    -- Like the Java two-argument overload, this does not enforce the boundary
    -- or repair stale reverse entries when existing references/IDs are replaced.
    PROCEDURE registerPredefined(p_mapper IN OUT NOCOPY mapper_t,
                                 p_reference reference_t, p_id reference_id_t);
    FUNCTION getReferenceId(p_mapper IN OUT NOCOPY mapper_t,
                            p_reference reference_t) RETURN reference_id_t;
    FUNCTION getReference(p_mapper mapper_t, p_id reference_id_t) RETURN reference_t;
    FUNCTION isKnownSymbol(p_mapper mapper_t, p_reference reference_t) RETURN BOOLEAN;
    FUNCTION isKnownId(p_mapper mapper_t, p_id reference_id_t) RETURN BOOLEAN;
    FUNCTION getAllMappings(p_mapper mapper_t) RETURN reference_to_id_t;
END dax_reference_mapper;
/
SHOW ERRORS PACKAGE dax_reference_mapper
