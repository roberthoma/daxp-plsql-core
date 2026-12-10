-- Install the specification and body before running this smoke test.
DECLARE
    l_mapper dax_reference_mapper.mapper_t;
    l_other  dax_reference_mapper.mapper_t;
    l_predefined dax_reference_mapper.predefined_reference_t;
    l_copy dax_reference_mapper.reference_to_id_t;
    l_id PLS_INTEGER;
    PROCEDURE check_result(p_ok BOOLEAN, p_message VARCHAR2) IS
    BEGIN
        IF p_ok IS NULL OR NOT p_ok THEN
            raise_application_error(-20999, p_message);
        END IF;
    END;
BEGIN
    dax_reference_mapper.initialize(l_mapper, 101);
    l_predefined.reference_value := 'FIX';
    l_predefined.reference_id := 1;
    dax_reference_mapper.registerPredefined(l_mapper, l_predefined);
    l_id := dax_reference_mapper.getReferenceId(l_mapper, 'FIX');
    check_result(l_id = 1, 'Predefined lookup');
    l_id := dax_reference_mapper.getReferenceId(l_mapper, 'CRM');
    check_result(l_id = 101, 'First dynamic ID');
    l_id := dax_reference_mapper.getReferenceId(l_mapper, 'CRM');
    check_result(l_id = 101, 'Repeated lookup');
    check_result(dax_reference_mapper.getReference(l_mapper, 101) = 'CRM', 'Reverse lookup');
    check_result(dax_reference_mapper.getReference(l_mapper, 999) IS NULL, 'Unknown ID');
    check_result(dax_reference_mapper.isKnownSymbol(l_mapper, 'CRM'), 'Known reference');
    check_result(NOT dax_reference_mapper.isKnownSymbol(l_mapper, NULL), 'Null reference');
    check_result(dax_reference_mapper.isKnownId(l_mapper, 1), 'Known ID');
    
    l_copy := dax_reference_mapper.getAllMappings(l_mapper);
    l_copy.DELETE('CRM');
    check_result(dax_reference_mapper.isKnownSymbol(l_mapper, 'CRM'), 'Copy independence');
    l_id := dax_reference_mapper.getReferenceId(l_other, 'OTHER');
    check_result(l_id = 1, 'Independent default mapper');
    l_predefined.reference_id := 101;
    BEGIN
        dax_reference_mapper.registerPredefined(l_mapper, l_predefined);
        raise_application_error(-20999, 'Expected predefined boundary rejection');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE != -20004 THEN RAISE; END IF;
    END;
    BEGIN
        l_id := dax_reference_mapper.getReferenceId(l_mapper, NULL);
        raise_application_error(-20999, 'Expected null rejection');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE != -20002 THEN RAISE; END IF;
    END;
    -- The direct overload intentionally permits IDs at/above the start boundary.
    dax_reference_mapper.registerPredefined(l_mapper, 'DIRECT', 500);
    check_result(dax_reference_mapper.getReference(l_mapper, 500) = 'DIRECT', 'Direct registration');
    dax_reference_mapper.initialize(l_mapper, 2147483647);
    l_id := dax_reference_mapper.getReferenceId(l_mapper, 'MAX');
    check_result(l_id = 2147483647, 'Maximum int');
    l_id := dax_reference_mapper.getReferenceId(l_mapper, 'MIN');
    check_result(l_id = -2147483648, 'Java int wraparound');
    DBMS_OUTPUT.PUT_LINE('DaxReferenceMapper smoke test passed');
END;
/
