-- Run after installing dax_tag_codec_pkg.sql and its dependencies.
SET SERVEROUTPUT ON
DECLARE
    l_mapper dax_reference_mapper.mapper_t;
    l_tag dax_protocol_types.tag_t;
    l_wire dax_protocol_types.text_t;
    c_app_id CONSTANT PLS_INTEGER := 101;
    c_foreign_id CONSTANT PLS_INTEGER := 102;

    PROCEDURE verify(p_condition BOOLEAN, p_label VARCHAR2) IS
    BEGIN
        IF p_condition IS NULL OR NOT p_condition THEN
            raise_application_error(-20999, 'Assertion failed: ' || p_label);
        END IF;
    END verify;
BEGIN
    dax_reference_mapper.initialize(l_mapper);
    dax_reference_mapper.registerPredefined(l_mapper, '$', 0);
    dax_reference_mapper.registerPredefined(l_mapper, 'CRM', c_app_id);
    dax_reference_mapper.registerPredefined(l_mapper, 'FIX', c_foreign_id);

    l_tag := dax_tag_codec.decode('$:1', c_app_id, l_mapper);
    verify(l_tag.namespace_id = 0 AND l_tag.tag_id = 1, 'decode core tag');
    verify(dax_tag_codec.encode(l_tag, 0, l_mapper) = '$:1', 'core tag stays qualified');

    l_tag := dax_tag_codec.decode('2080', c_app_id, l_mapper);
    verify(l_tag.namespace_id = c_app_id AND l_tag.tag_id = 2080, 'decode local tag');
    verify(dax_tag_codec.encode(l_tag, c_app_id, l_mapper) = '2080', 'compact local tag');
    verify(dax_tag_codec.encode(l_tag, c_app_id, l_mapper, TRUE) = 'CRM:2080', 'qualified local tag');

    l_tag := dax_tag_codec.decode('FIX:2075', c_app_id, l_mapper);
    verify(l_tag.namespace_id = c_foreign_id AND l_tag.tag_id = 2075, 'decode foreign tag');
    l_wire := dax_tag_codec.encode(l_tag, c_app_id, l_mapper);
    verify(l_wire = 'FIX:2075', 'qualified foreign tag');
    l_tag := dax_tag_codec.decode(l_wire, c_app_id, l_mapper);
    verify(l_tag.namespace_id = c_foreign_id AND l_tag.tag_id = 2075, 'foreign tag round-trip');

    l_tag.namespace_id := 999;
    BEGIN
        l_wire := dax_tag_codec.encode(l_tag, c_app_id, l_mapper);
        raise_application_error(-20999, 'Encoded an unmapped foreign namespace');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE <> -20110 THEN RAISE; END IF;
    END;

    DBMS_OUTPUT.PUT_LINE('DaxTagCodec tests passed');
END;
/
