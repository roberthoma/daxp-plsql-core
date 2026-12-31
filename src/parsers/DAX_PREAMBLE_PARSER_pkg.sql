-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Install after dax_core_constants, dax_reference_mapper and dax_parser_wire.
CREATE OR REPLACE PACKAGE dax_preamble_parser AS
    FUNCTION parse_preamble(
        p_wire IN CLOB,
        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t
    ) RETURN dax_protocol_types.preamble_t;

    -- Also returns the one-based CLOB offset of the message body.
    PROCEDURE read_preamble(
        p_wire IN CLOB,
        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t,
        p_preamble OUT dax_protocol_types.preamble_t,
        p_body_start OUT INTEGER
    );
END dax_preamble_parser;
/
SHOW ERRORS PACKAGE dax_preamble_parser

CREATE OR REPLACE PACKAGE BODY dax_preamble_parser AS
    FUNCTION parse_separator(p_text VARCHAR2) RETURN dax_protocol_types.operator_t IS
        l_digits VARCHAR2(32767) := UPPER(p_text);
        l_base PLS_INTEGER := 10;
        l_value PLS_INTEGER := 0;
        l_digit PLS_INTEGER;
        l_char dax_protocol_types.operator_t;
    BEGIN
        IF SUBSTR(l_digits, 1, 1) = '+' THEN
            l_digits := SUBSTR(l_digits, 2);
        END IF;
        IF SUBSTR(l_digits, 1, 2) = '0X' THEN
            l_base := 16;
            l_digits := SUBSTR(l_digits, 3);
        ELSIF SUBSTR(l_digits, 1, 1) = '#' THEN
            l_base := 16;
            l_digits := SUBSTR(l_digits, 2);
        ELSIF SUBSTR(l_digits, 1, 1) = '0' AND LENGTH(l_digits) > 1 THEN
            l_base := 8;
        END IF;
        IF l_digits IS NULL THEN
            dax_parser_wire.fail('Invalid pair separator');
        END IF;
        FOR i IN 1 .. LENGTH(l_digits) LOOP
            l_digit := INSTR('0123456789ABCDEF', SUBSTR(l_digits, i, 1)) - 1;
            IF l_digit < 0 OR l_digit >= l_base THEN
                dax_parser_wire.fail('Invalid pair separator');
            END IF;
            l_value := l_value * l_base + l_digit;
            IF l_value > 127 THEN
                dax_parser_wire.fail('Pair separator must be ASCII');
            END IF;
        END LOOP;
        l_char := CHR(l_value);
        RETURN l_char;
    END;

    PROCEDURE read_preamble(
        p_wire IN CLOB,
        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t,
        p_preamble OUT dax_protocol_types.preamble_t,
        p_body_start OUT INTEGER
    ) IS
        l_open INTEGER;
        l_close INTEGER;
        l_text dax_protocol_types.text_t;
        l_start PLS_INTEGER := 1;
        l_next PLS_INTEGER;
        l_operator PLS_INTEGER;
        l_tag dax_protocol_types.text_t;
        l_value dax_protocol_types.text_t;
    BEGIN
        IF p_wire IS NULL OR DBMS_LOB.GETLENGTH(p_wire) = 0 THEN
            dax_parser_wire.fail('Frame is empty');
        END IF;
        l_open := DBMS_LOB.INSTR(p_wire, dax_core_constants.PREAMBLE_OPENING_BRACE);
        IF l_open < 2 OR NVL(dax_parser_wire.trim_wire(dax_parser_wire.wire_slice(p_wire, 1, l_open)), CHR(0))
                <> dax_core_constants.DAXP_SYMBOL THEN
            dax_parser_wire.fail('Invalid DAXP header or missing preamble');
        END IF;
        l_close := DBMS_LOB.INSTR(p_wire, dax_core_constants.PREAMBLE_CLOSING_BRACE, l_open + 1);
        IF l_close = 0 THEN
            dax_parser_wire.fail('Missing closing preamble brace');
        END IF;
        l_text := dax_parser_wire.wire_slice(p_wire, l_open + 1, l_close);
        IF dax_parser_wire.trim_wire(l_text) IS NULL THEN
            dax_parser_wire.fail('Preamble is empty');
        END IF;
        p_preamble.pair_separator := dax_core_constants.DEFAULT_PAIR_SEPARATOR;
        WHILE l_start <= LENGTH(l_text) LOOP
            l_next := INSTR(l_text, dax_core_constants.PREAMBLE_PAIR_SEPARATOR, l_start);
            IF l_next = 0 THEN
                l_next := LENGTH(l_text) + 1;
            END IF;
            l_operator := INSTR(l_text, dax_core_constants.OPERATOR_EQUAL, l_start);
            IF l_operator = 0 OR l_operator >= l_next THEN
                dax_parser_wire.fail('Missing equals sign in preamble field');
            END IF;
            l_tag := UPPER(dax_parser_wire.trim_wire(SUBSTR(l_text, l_start, l_operator - l_start)));
            l_value := SUBSTR(l_text, l_operator + 1, l_next - l_operator - 1);
            CASE l_tag
                WHEN 'V' THEN p_preamble.protocol_version := UPPER(dax_parser_wire.trim_wire(l_value));
                WHEN 'EN' THEN p_preamble.encoding := l_value;
                WHEN 'NS' THEN
                    p_preamble.namespace_id :=
                        dax_reference_mapper.getReferenceId(p_namespace_mapper, l_value);
                WHEN 'MQ' THEN p_preamble.msg_cnt := dax_parser_wire.parse_integer(l_value, 'MQ');
                WHEN 'PS' THEN p_preamble.pair_separator := parse_separator(l_value);
                -- Recognized Java fields with no slot in the shared PL/SQL record.
                WHEN 'DAXP' THEN NULL;
                WHEN 'I' THEN NULL;
                WHEN 'SN' THEN NULL;
                WHEN 'GS' THEN NULL;
                WHEN 'RS' THEN NULL;
                WHEN 'US' THEN NULL;
                ELSE dax_parser_wire.fail('Unknown preamble tag: ' || SUBSTR(l_tag, 1, 100));
            END CASE;
            l_start := l_next + 1;
        END LOOP;
        p_body_start := l_close + 1;
    END;

    FUNCTION parse_preamble(
        p_wire IN CLOB,
        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t
    ) RETURN dax_protocol_types.preamble_t IS
        l_preamble dax_protocol_types.preamble_t;
        l_body_start INTEGER;
    BEGIN
        read_preamble(p_wire, p_namespace_mapper, l_preamble, l_body_start);
        RETURN l_preamble;
    END parse_preamble;

END dax_preamble_parser;
/
SHOW ERRORS PACKAGE BODY dax_preamble_parser
