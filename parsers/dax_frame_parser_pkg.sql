-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Install after dax_core_constants, dax_core_tags, dax_protocol_types,
-- dax_reference_mapper, dax_tag_parser, dax_parser_wire and dax_preamble_parser.
-- Register the core prefix '$' with ID 0 in the caller's namespace mapper.
CREATE OR REPLACE PACKAGE dax_frame_parser AS
    FUNCTION parse_preamble(
        p_wire IN CLOB,
        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t
    ) RETURN dax_protocol_types.preamble_t;

    FUNCTION parseFrame(
        p_wire IN CLOB,
        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t
    ) RETURN dax_protocol_types.frame_t;
END dax_frame_parser;
/
SHOW ERRORS PACKAGE dax_frame_parser

CREATE OR REPLACE PACKAGE BODY dax_frame_parser AS
    FUNCTION parse_preamble(
        p_wire IN CLOB,
        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t
    ) RETURN dax_protocol_types.preamble_t IS
    BEGIN
        RETURN dax_preamble_parser.parse_preamble(p_wire, p_namespace_mapper);
    END parse_preamble;

    FUNCTION next_pair_end(p_wire CLOB, p_start INTEGER, p_separator VARCHAR2)
        RETURN INTEGER IS
        l_segment_start INTEGER := p_start;
        l_end INTEGER;
        l_segment dax_protocol_types.text_t;
        l_last PLS_INTEGER;
        l_escaped BOOLEAN;
    BEGIN
        LOOP
            l_end := DBMS_LOB.INSTR(p_wire, p_separator, l_segment_start);
            IF l_end = 0 THEN
                RETURN 0;
            END IF;
            l_segment := dax_parser_wire.wire_slice(p_wire, l_segment_start, l_end);
            l_last := NVL(LENGTH(l_segment), 0);
            l_escaped := FALSE;
            WHILE l_last > 0 AND SUBSTR(l_segment, l_last, 1) = dax_core_constants.ESCAPE_CHAR LOOP
                l_escaped := NOT l_escaped;
                l_last := l_last - 1;
            END LOOP;
            IF NOT l_escaped THEN
                RETURN l_end;
            END IF;
            l_segment_start := l_end + 1;
        END LOOP;
    END;

    FUNCTION unescape_value(p_text VARCHAR2, p_separator VARCHAR2) RETURN VARCHAR2 IS
        l_value dax_protocol_types.text_t;
        l_index PLS_INTEGER := 1;
        l_char dax_protocol_types.operator_t;
        l_next dax_protocol_types.operator_t;
    BEGIN
        WHILE l_index <= LENGTH(p_text) LOOP
            l_char := SUBSTR(p_text, l_index, 1);
            IF l_char = dax_core_constants.ESCAPE_CHAR THEN
                l_next := SUBSTR(p_text, l_index + 1, 1);
                IF l_next IN (p_separator, dax_core_constants.ESCAPE_CHAR) THEN
                    l_char := l_next;
                    l_index := l_index + 1;
                END IF;
            END IF;
            l_value := l_value || l_char;
            l_index := l_index + 1;
        END LOOP;
        RETURN l_value;
    END;

    FUNCTION ascii_sum(p_text VARCHAR2) RETURN PLS_INTEGER IS
        l_sum PLS_INTEGER := 0;
        l_code NUMBER;
    BEGIN
        -- Java's US-ASCII encoder replaces each unmappable character with '?'.
        FOR i IN 1 .. NVL(LENGTHC(p_text), 0) LOOP
            l_code := ASCII(SUBSTRC(p_text, i, 1));
            l_sum := l_sum + CASE WHEN l_code < 128 THEN l_code ELSE 63 END;
        END LOOP;
        RETURN l_sum;
    END;

    FUNCTION tag_key(p_tag dax_protocol_types.tag_t) RETURN dax_protocol_types.tag_key_t IS
    BEGIN
        RETURN TO_CHAR(p_tag.namespace_id, 'TM9') || dax_core_constants.NAMESPACE_TAG_SEPARATOR
               || TO_CHAR(p_tag.tag_id, 'TM9');
    END;

    PROCEDURE append_tag_set(
        p_pair IN OUT NOCOPY dax_protocol_types.pair_t,
        p_namespace_id PLS_INTEGER,
        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t
    ) IS
        l_tags dax_protocol_types.tag_list_t;
        TYPE seen_tags_t IS TABLE OF BOOLEAN INDEX BY VARCHAR2(23);
        l_seen seen_tags_t;
        l_key dax_protocol_types.tag_key_t;
    BEGIN
        l_tags := dax_tag_parser.parseDaxTagList(p_pair.text_value, p_namespace_id, p_namespace_mapper);
        p_pair.value_kind := dax_protocol_types.c_value_tag_set;
        p_pair.text_value := NULL;
        FOR i IN 1 .. l_tags.COUNT LOOP
            l_key := tag_key(l_tags(i));
            IF NOT l_seen.EXISTS(l_key) THEN
                l_seen(l_key) := TRUE;
                p_pair.tag_set_value.EXTEND;
                p_pair.tag_set_value(p_pair.tag_set_value.LAST) := l_tags(i);
            END IF;
        END LOOP;
    END;

    FUNCTION parseFrame(
        p_wire IN CLOB,
        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t
    ) RETURN dax_protocol_types.frame_t IS
        l_frame dax_protocol_types.frame_t;
        l_message dax_protocol_types.message_t;
        l_empty_message dax_protocol_types.message_t;
        l_empty_block dax_protocol_types.block_t;
        l_pair dax_protocol_types.pair_t;
        l_empty_pair dax_protocol_types.pair_t;
        l_start INTEGER;
        l_end INTEGER;
        l_length INTEGER;
        l_separator dax_protocol_types.operator_t;
        l_token dax_protocol_types.text_t;
        l_tag_text dax_protocol_types.text_t;
        l_raw_value dax_protocol_types.text_t;
        l_operator PLS_INTEGER;
        l_key dax_protocol_types.tag_key_t;
        l_system_tag PLS_INTEGER;
        l_checksum PLS_INTEGER := 0;
        l_in_message BOOLEAN := FALSE;
    BEGIN
        dax_preamble_parser.read_preamble(p_wire, p_namespace_mapper, l_frame.preamble, l_start);
        l_separator := l_frame.preamble.pair_separator;
        IF l_separator IS NULL OR l_separator = dax_core_constants.ESCAPE_CHAR THEN
            dax_parser_wire.fail('Invalid pair separator');
        END IF;

        l_length := DBMS_LOB.GETLENGTH(p_wire);
        WHILE l_start <= l_length LOOP
            l_end := next_pair_end(p_wire, l_start, l_separator);
            IF l_end = 0 THEN
                dax_parser_wire.fail('Unterminated DAXP pair');
            END IF;
            l_token := dax_parser_wire.wire_slice(p_wire, l_start, l_end);
            l_operator := 1;
            l_pair := l_empty_pair;
            WHILE l_operator <= NVL(LENGTH(l_token), 0) LOOP
                l_pair.operator := SUBSTR(l_token, l_operator, 1);
                EXIT WHEN l_pair.operator IN (
                    dax_core_constants.OPERATOR_EQUAL, dax_core_constants.OPERATOR_REFERENCE,
                    dax_core_constants.OPERATOR_ACTION
                );
                l_operator := l_operator + 1;
            END LOOP;
            IF l_operator > NVL(LENGTH(l_token), 0) THEN
                dax_parser_wire.fail('Missing DAXP pair operator');
            END IF;

            l_tag_text := dax_parser_wire.trim_wire(SUBSTR(l_token, 1, l_operator - 1));
            l_raw_value := SUBSTR(l_token, l_operator + 1);
            l_pair.tag := dax_tag_parser.parseDaxTag(
                l_tag_text, l_frame.preamble.namespace_id, p_namespace_mapper
            );
            l_key := tag_key(l_pair.tag);
            l_system_tag := NULL;
            IF l_pair.tag.namespace_id = dax_core_constants.DAXP_NAMESPACE_ID THEN
                l_system_tag := l_pair.tag.tag_id;
            END IF;

            IF NOT l_in_message THEN
                IF l_system_tag IS NULL OR l_system_tag <> dax_core_tags.MSG_TYPE THEN
                    dax_parser_wire.fail('First pair must be MSG_TYPE');
                END IF;
                l_message := l_empty_message;
                l_message.body.current_block_idx := 0;
                l_message.body.blocks(0) := l_empty_block;
                l_in_message := TRUE;
            ELSIF l_system_tag = dax_core_tags.MSG_TYPE THEN
                dax_parser_wire.fail('Missing CHECKSUM before the next MSG_TYPE');
            END IF;

            IF l_system_tag = dax_core_tags.CHECKSUM THEN
                l_pair.value_kind := dax_protocol_types.c_value_integer;
                l_pair.integer_value := dax_parser_wire.parse_integer(l_raw_value, 'CHECKSUM');
                IF l_pair.integer_value <> l_checksum THEN
                    dax_parser_wire.fail('Checksum validation failed');
                END IF;
                l_message.trailer.pairs(l_key) := l_pair;
                l_frame.messages.EXTEND;
                l_frame.messages(l_frame.messages.LAST) := l_message;
                l_checksum := 0;
                l_in_message := FALSE;
            ELSE
                l_checksum := MOD(l_checksum + ascii_sum(l_tag_text) + ascii_sum(l_raw_value), 256);
                l_pair.text_value := unescape_value(l_raw_value, l_separator);
                IF l_system_tag = dax_core_tags.REQ_FIELD_LIST THEN
                    append_tag_set(l_pair, l_frame.preamble.namespace_id, p_namespace_mapper);
                END IF;

                IF l_system_tag = dax_core_tags.MSG_TYPE THEN
                    l_message.head.pairs(l_key) := l_pair;
                ELSIF l_system_tag = dax_core_tags.MSG_BLOCK_QUANTITY THEN
                    IF NOT l_message.head.pairs.EXISTS(l_key) THEN
                        l_pair.value_kind := dax_protocol_types.c_value_integer;
                        l_pair.integer_value := dax_parser_wire.parse_integer(l_pair.text_value, 'MSG_BLOCK_QUANTITY');
                        l_pair.text_value := NULL;
                        l_message.head.pairs(l_key) := l_pair;
                    END IF;
                ELSE
                    IF l_system_tag = dax_core_tags.BLOCK_INDEX THEN
                        l_message.body.current_block_idx := l_message.body.current_block_idx + 1;
                        l_message.body.blocks(l_message.body.current_block_idx) := l_empty_block;
                    END IF;
                    l_message.body.blocks(l_message.body.current_block_idx).pairs(l_key) := l_pair;
                END IF;
            END IF;
            l_start := l_end + 1;
        END LOOP;

        IF l_in_message THEN
            dax_parser_wire.fail('Missing trailing CHECKSUM');
        END IF;
        IF l_frame.preamble.msg_cnt = -1 THEN
            l_frame.preamble.msg_cnt := l_frame.messages.COUNT;
        ELSIF l_frame.preamble.msg_cnt <> l_frame.messages.COUNT THEN
            dax_parser_wire.fail('Message count does not match the preamble');
        END IF;
        RETURN l_frame;
    END parseFrame;
END dax_frame_parser;
/
SHOW ERRORS PACKAGE BODY dax_frame_parser
