-- Run after installing dax_pair_codec_pks.sql and dax_pair_codec_pkb.sql.
SET SERVEROUTPUT ON
DECLARE
    l_mapper dax_reference_mapper.mapper_t;
    l_tag dax_protocol_types.tag_t;
    l_pair dax_protocol_types.pair_t;
    l_preamble dax_protocol_types.preamble_t;
    l_wire dax_protocol_types.text_t;
    c_escape CONSTANT VARCHAR2(1) := CHR(92);

    PROCEDURE verify(p_ok BOOLEAN, p_label VARCHAR2) IS
    BEGIN
        IF p_ok IS NULL OR NOT p_ok THEN
            raise_application_error(-20999, 'Assertion failed: ' || p_label);
        END IF;
    END verify;
BEGIN
    dax_reference_mapper.initialize(l_mapper);
    l_preamble.namespace_id := 101;
    l_preamble.pair_separator := '|';
    l_tag.namespace_id := l_preamble.namespace_id;
    l_tag.tag_id := 20;

    l_pair := dax_pair_codec.decode(l_tag, 'a|b' || c_escape, '=', 101, l_mapper);
    verify(l_pair.value_kind = dax_protocol_types.c_value_text
        AND l_pair.text_value = 'a|b' || c_escape, 'decode text');
    verify(dax_pair_codec.encode(l_pair, l_preamble, l_mapper) =
        '20=a' || c_escape || '|b' || c_escape || c_escape || '|', 'escape the separator and backslash');

    l_pair := dax_pair_codec.decode(l_tag, 'N', '^', 101, l_mapper);
    verify(dax_pair_codec.encode(l_pair, l_preamble, l_mapper) = '20^N|', 'explicit null action');

    l_pair.value_kind := dax_protocol_types.c_value_number;
    l_pair.number_value := 1.5;
    l_pair.operator := '=';
    verify(dax_pair_codec.encode(l_pair, l_preamble, l_mapper) = '20=1.5|', 'decimal encoding');

    l_tag.namespace_id := dax_core_constants.DAXP_NAMESPACE_ID;
    l_tag.tag_id := dax_core_tags.REQ_FIELD_LIST;
    l_pair := dax_pair_codec.decode(l_tag, '20;21;20', '=', 101, l_mapper);
    verify(l_pair.value_kind = dax_protocol_types.c_value_tag_set
        AND l_pair.tag_set_value.COUNT = 2, 'deduplicate requested tags');
    verify(dax_pair_codec.encode(l_pair, l_preamble, l_mapper) = '$:108=20;21|', 'encode requested tags');

    l_pair.operator := ':';
    BEGIN
        l_wire := dax_pair_codec.encode(l_pair, l_preamble, l_mapper);
        raise_application_error(-20999, 'Invalid operator accepted');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE <> -20111 THEN RAISE; END IF;
    END;

    DBMS_OUTPUT.PUT_LINE('DaxPairCodec tests passed');
END;
/
