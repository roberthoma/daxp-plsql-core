-- Run after installing dax_preamble_codec_pks.sql and dax_preamble_codec_pkb.sql.
SET SERVEROUTPUT ON
DECLARE
    l_mapper dax_reference_mapper.mapper_t;
    l_preamble dax_protocol_types.preamble_t;
    l_decoded dax_protocol_types.preamble_t;
    l_wire dax_protocol_types.text_t;

    PROCEDURE verify(p_ok BOOLEAN, p_label VARCHAR2) IS
    BEGIN
        IF p_ok IS NULL OR NOT p_ok THEN
            raise_application_error(-20999, 'Assertion failed: ' || p_label);
        END IF;
    END verify;

    PROCEDURE expect_encode_error(p_label VARCHAR2) IS
        l_unused dax_protocol_types.text_t;
    BEGIN
        l_unused := dax_preamble_codec.encode(l_preamble, l_mapper);
        raise_application_error(-20999, 'Expected encode error: ' || p_label);
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE <> -20112 THEN
                RAISE;
            END IF;
    END expect_encode_error;
BEGIN
    dax_reference_mapper.initialize(l_mapper);
    dax_reference_mapper.registerPredefined(l_mapper, 'CRM', 101);

    l_preamble.protocol_version := 'v1';
    l_preamble.encoding := 'UTF-8';
    l_preamble.namespace_id := 101;
    l_preamble.msg_cnt := 1;
    l_preamble.pair_separator := dax_core_constants.DEFAULT_PAIR_SEPARATOR;

    l_wire := dax_preamble_codec.encode(l_preamble, l_mapper);
    verify(l_wire = 'DAXP{V=v1|EN=UTF-8|NS=CRM}', 'omit default separator and single-message count');
    l_decoded := dax_preamble_codec.decode(l_wire, l_mapper);
    verify(l_decoded.protocol_version = 'V1'
        AND l_decoded.encoding = 'UTF-8'
        AND l_decoded.namespace_id = 101
        AND l_decoded.msg_cnt = -1
        AND l_decoded.pair_separator = dax_core_constants.DEFAULT_PAIR_SEPARATOR, 'decode default preamble');

    l_preamble.msg_cnt := 2;
    l_preamble.pair_separator := '|';
    l_wire := dax_preamble_codec.encode(l_preamble, l_mapper);
    verify(l_wire = 'DAXP{V=v1|EN=UTF-8|NS=CRM|MQ=2|PS=0x7C}', 'encode MQ and custom separator');
    l_decoded := dax_preamble_codec.decode(l_wire || 'body', l_mapper);
    verify(l_decoded.msg_cnt = 2 AND l_decoded.pair_separator = '|'
        AND l_decoded.namespace_id = 101, 'round trip and ignore body');

    l_preamble.encoding := 'UTF-8|MQ=3';
    expect_encode_error('reserved delimiter');
    l_preamble.encoding := NULL;
    l_preamble.pair_separator := dax_core_constants.ESCAPE_CHAR;
    expect_encode_error('escape character as separator');
    l_preamble.pair_separator := '|';
    l_preamble.namespace_id := 999;
    expect_encode_error('unmapped namespace');

    DBMS_OUTPUT.PUT_LINE('DaxPreambleCodec tests passed');
END;
/
