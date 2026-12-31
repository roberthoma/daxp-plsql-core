-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
CREATE OR REPLACE PACKAGE BODY dax_reference_mapper AS
    PROCEDURE initialize(p_mapper OUT mapper_t, p_begin_id reference_id_t DEFAULT 1) IS
    BEGIN
        IF p_begin_id IS NULL THEN
            raise_application_error(-20001, 'Begin ID cannot be null');
        END IF;
        p_mapper.reference_to_id.DELETE;
        p_mapper.id_to_reference.DELETE;
        p_mapper.begin_id := p_begin_id;
        p_mapper.next_id := p_begin_id;
    END initialize;

    PROCEDURE registerPredefined(p_mapper IN OUT NOCOPY mapper_t,
                                 p_reference reference_t, p_id reference_id_t) IS
    BEGIN
        IF p_reference IS NULL THEN
            raise_application_error(-20002, 'Reference cannot be null');
        END IF;
        IF p_id IS NULL THEN
            raise_application_error(-20003, 'ID cannot be null');
        END IF;
        p_mapper.reference_to_id(p_reference) := p_id;
        p_mapper.id_to_reference(p_id) := p_reference;
    END registerPredefined;

    PROCEDURE registerPredefined(p_mapper IN OUT NOCOPY mapper_t,
                                 p_reference predefined_reference_t) IS
    BEGIN
        IF p_reference.reference_id >= p_mapper.begin_id THEN
            raise_application_error(-20004,
                'Predefined reference ID must be less than ' || p_mapper.begin_id);
        END IF;
        registerPredefined(p_mapper, p_reference.reference_value, p_reference.reference_id);
    END registerPredefined;

    FUNCTION getReferenceId(p_mapper IN OUT NOCOPY mapper_t,
                            p_reference reference_t) RETURN reference_id_t IS
        l_id reference_id_t;
    BEGIN
        IF p_reference IS NULL THEN
            raise_application_error(-20002, 'Reference cannot be null');
        END IF;
        IF p_mapper.reference_to_id.EXISTS(p_reference) THEN
            RETURN p_mapper.reference_to_id(p_reference);
        END IF;
        l_id := p_mapper.next_id;
        -- AtomicInteger.getAndIncrement wraps at the signed Java int limit.
        IF l_id = 2147483647 THEN
            p_mapper.next_id := -2147483648;
        ELSE
            p_mapper.next_id := l_id + 1;
        END IF;
        p_mapper.id_to_reference(l_id) := p_reference;
        p_mapper.reference_to_id(p_reference) := l_id;
        RETURN l_id;
    END getReferenceId;

    FUNCTION getReference(p_mapper mapper_t, p_id reference_id_t) RETURN reference_t IS
    BEGIN
        IF p_id IS NULL THEN
            raise_application_error(-20003, 'ID cannot be null');
        END IF;
        IF p_mapper.id_to_reference.EXISTS(p_id) THEN
            RETURN p_mapper.id_to_reference(p_id);
        END IF;
        RETURN NULL;
    END getReference;

    FUNCTION isKnownSymbol(p_mapper mapper_t, p_reference reference_t) RETURN BOOLEAN IS
    BEGIN
        IF p_reference IS NULL THEN
            RETURN FALSE;
        END IF;
        RETURN p_mapper.reference_to_id.EXISTS(p_reference);
    END isKnownSymbol;

    FUNCTION isKnownId(p_mapper mapper_t, p_id reference_id_t) RETURN BOOLEAN IS
    BEGIN
        IF p_id IS NULL THEN
            raise_application_error(-20003, 'ID cannot be null');
        END IF;
        RETURN p_mapper.id_to_reference.EXISTS(p_id);
    END isKnownId;

    FUNCTION getAllMappings(p_mapper mapper_t) RETURN reference_to_id_t IS
    BEGIN
        RETURN p_mapper.reference_to_id;
    END getAllMappings;
END dax_reference_mapper;
/
SHOW ERRORS PACKAGE BODY dax_reference_mapper
