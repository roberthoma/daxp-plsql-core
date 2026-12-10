-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Run after installing dax_frame_parser.sql and its dependencies.
SET SERVEROUTPUT ON
DECLARE
    l_mapper dax_reference_mapper.mapper_t;
    l_frame dax_protocol_types.frame_t;
    l_preamble dax_protocol_types.preamble_t;
    l_wire CLOB;
    l_payload VARCHAR2(1000);
    l_crm_key VARCHAR2(30);
    l_sep VARCHAR2(1) := CHR(1);

    PROCEDURE verify(p_condition BOOLEAN, p_label VARCHAR2) IS
    BEGIN
        IF p_condition IS NULL OR NOT p_condition THEN
            raise_application_error(-20990, 'Assertion failed: ' || p_label);
        END IF;
    END;

    PROCEDURE expect_frame_error(p_wire CLOB, p_message VARCHAR2) IS
        l_result dax_protocol_types.frame_t;
    BEGIN
        l_result := dax_frame_parser.parseFrame(p_wire, l_mapper);
        raise_application_error(-20990, 'Expected parse failure: ' || p_message);
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE <> -20108 OR INSTR(SQLERRM, p_message) = 0 THEN
                RAISE;
            END IF;
    END;
BEGIN
    dax_logger.info('Start dax_frame_parser_test');
    dax_reference_mapper.initialize(l_mapper, 101);
    dax_reference_mapper.registerPredefined(l_mapper, dax_core_constants.DAXP_NAMESPACE_TAG_PREFIX, 0);
    l_preamble := dax_frame_parser.parse_preamble('DAXP{V=v1}bad body', l_mapper);
    verify(l_preamble.protocol_version = 'V1', 'preamble only');

    -- Java DaxFrameParserTest.parseFrame_03.
    l_wire := 'DAXP{V=v0.1.0|EN=UTF-8|NS=CRM}' ||
        REPLACE('$:1=CDD|$:5=INST|$:8=2000|2080=Big bike|2001=123|2002=Robert|$:9=165|', '|', l_sep);
    
    l_frame := dax_frame_parser.parseFrame(l_wire, l_mapper);


    l_crm_key := TO_CHAR(l_frame.preamble.namespace_id, 'TM9') || ':2080';
    verify(l_frame.preamble.msg_cnt = 1, 'inferred message count');
    verify(l_frame.messages(1).head.pairs('0:1').text_value = 'CDD', 'message type');
    verify(l_frame.messages(1).body.blocks(0).pairs(l_crm_key).text_value = 'Big bike', 'Java fixture');
    verify(l_frame.messages(1).trailer.pairs('0:9').integer_value = 165, 'checksum');

    expect_frame_error(NULL, 'Frame is empty');
    expect_frame_error('DAXP{V=v1', 'Missing closing preamble brace');
    expect_frame_error(REPLACE(l_wire, 'Big bike', 'Big pike'), 'Checksum validation failed');
    expect_frame_error(SUBSTR(l_wire, 1, LENGTH(l_wire) - 1), 'Unterminated DAXP pair');
    expect_frame_error(SUBSTR(l_wire, 1, INSTR(l_wire, '$:9') - 1), 'Missing trailing CHECKSUM');
    expect_frame_error('DAXP{V=v1|PS=0x5C}', 'Invalid pair separator');
    expect_frame_error('DAXP{V=v1|PS=0x7C}$:5=INST|', 'First pair must be MSG_TYPE');

    -- Explicit separator, block, requested tag set and escaped field.
    l_payload := '$:1=X|$:3=1|$:4=1|$:108=2080;2080|2080=A' || CHR(92) || '|B' ||
        TO_CHAR(UNISTR('\D83D\DE00')) || '|$:9=150|';
    l_wire := 'DAXP{V=v1|NS=CRM|MQ=2|PS=0x7C}' || l_payload || l_payload;
    l_frame := dax_frame_parser.parseFrame(l_wire, l_mapper);
    verify(l_frame.messages.COUNT = 2, 'two messages');
    verify(l_frame.messages(2).head.pairs('0:3').integer_value = 1, 'block count');
    verify(l_frame.messages(2).body.blocks(1).pairs('0:108').tag_set_value.COUNT = 1, 'tag set');
    verify(l_frame.messages(2).body.blocks(1).pairs(l_crm_key).text_value =
        'A|B' || TO_CHAR(UNISTR('\D83D\DE00')), 'escaped separator and supplementary character');
    expect_frame_error(REPLACE(l_wire, 'MQ=2', 'MQ=1'), 'Message count does not match the preamble');

    DBMS_OUTPUT.PUT_LINE('DaxFrameParser tests passed');
END;
/
