-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
CREATE OR REPLACE PACKAGE BODY dax_message_codec AS
    FUNCTION encode(
        p_message IN dax_protocol_types.message_t,
        p_preamble IN dax_protocol_types.preamble_t,
        p_namespace_mapper IN dax_reference_mapper.mapper_t
    ) RETURN CLOB IS
        c_core_id CONSTANT dax_protocol_types.id_t := dax_core_constants.DAXP_NAMESPACE_ID;

        c_core_prefix CONSTANT VARCHAR2(12) := TO_CHAR(c_core_id, 'TM9')
            || dax_core_constants.NAMESPACE_TAG_SEPARATOR;

        c_type_key CONSTANT dax_protocol_types.tag_key_t := c_core_prefix
            || TO_CHAR(dax_core_tags.MSG_TYPE, 'TM9');

        c_count_key CONSTANT dax_protocol_types.tag_key_t := c_core_prefix
            || TO_CHAR(dax_core_tags.MSG_BLOCK_QUANTITY, 'TM9');

        c_checksum_key CONSTANT dax_protocol_types.tag_key_t := c_core_prefix
            || TO_CHAR(dax_core_tags.CHECKSUM, 'TM9');
            
        l_wire CLOB;
        l_pair dax_protocol_types.pair_t;
        l_key dax_protocol_types.tag_key_t;
        l_checksum PLS_INTEGER := 0;

        PROCEDURE append_pair(p_pair IN dax_protocol_types.pair_t) IS
            l_tag dax_protocol_types.text_t;
            l_pair_wire dax_protocol_types.text_t;
            l_value_start PLS_INTEGER;
        BEGIN
            l_tag := dax_tag_codec.encode(p_pair.tag, p_preamble.namespace_id, p_namespace_mapper);
            l_pair_wire := dax_pair_codec.encode(p_pair, p_preamble, p_namespace_mapper);
            l_value_start := LENGTH(l_tag) + 2;
            -- Match the Java and PL/SQL parsers: sum the tag and escaped value.
            l_checksum := MOD(l_checksum + dax_parser_wire.ascii_sum(l_tag)
                + dax_parser_wire.ascii_sum(SUBSTR(l_pair_wire, l_value_start,
                    LENGTH(l_pair_wire) - l_value_start)), 256);
            l_wire := l_wire || l_pair_wire;
        END append_pair;
    BEGIN
        IF NOT p_message.head.pairs.EXISTS(c_type_key) THEN
            raise_application_error(-20113, 'Message is missing MSG_TYPE');
        END IF;
        l_pair := p_message.head.pairs(c_type_key);
        IF l_pair.tag.namespace_id IS NULL OR l_pair.tag.namespace_id <> c_core_id
            OR l_pair.tag.tag_id IS NULL OR l_pair.tag.tag_id <> dax_core_tags.MSG_TYPE
            OR l_pair.operator IS NULL OR l_pair.operator <> dax_core_constants.OPERATOR_EQUAL
            OR l_pair.value_kind IS NULL OR l_pair.value_kind <> dax_protocol_types.c_value_text
            OR TRIM(l_pair.text_value) IS NULL THEN
            raise_application_error(-20113, 'Invalid MSG_TYPE pair');
        END IF;

        l_key := p_message.head.pairs.FIRST;
        WHILE l_key IS NOT NULL LOOP
            IF l_key NOT IN (c_type_key, c_count_key) THEN
                raise_application_error(-20113, 'Unsupported message header pair');
            END IF;
            l_key := p_message.head.pairs.NEXT(l_key);
        END LOOP;
        IF p_message.trailer.pairs.COUNT >
            CASE WHEN p_message.trailer.pairs.EXISTS(c_checksum_key) THEN 1 ELSE 0 END THEN
            raise_application_error(-20113, 'Unsupported message trailer pair');
        END IF;
        IF p_message.body.blocks.COUNT > 1 OR
            (p_message.body.blocks.COUNT = 1 AND NOT p_message.body.blocks.EXISTS(0)) THEN
            raise_application_error(-20113, 'Only an unindexed body block is supported');
        END IF;

        append_pair(l_pair);
        IF p_message.body.blocks.EXISTS(0) THEN
            IF p_message.body.blocks(0).references_by_tag.COUNT > 0 THEN
                raise_application_error(-20113, 'Block reference maps are unsupported');
            END IF;
            l_key := p_message.body.blocks(0).pairs.FIRST;
            WHILE l_key IS NOT NULL LOOP
                l_pair := p_message.body.blocks(0).pairs(l_key);
                IF l_pair.tag.namespace_id = c_core_id AND l_pair.tag.tag_id IN (
                    dax_core_tags.MSG_TYPE, dax_core_tags.MSG_BLOCK_QUANTITY,
                    dax_core_tags.BLOCK_INDEX, dax_core_tags.CHECKSUM
                ) THEN
                    raise_application_error(-20113, 'Unexpected control tag in message body');
                END IF;
                append_pair(l_pair);
                l_key := p_message.body.blocks(0).pairs.NEXT(l_key);
            END LOOP;
        END IF;

        l_pair.tag.namespace_id := c_core_id;
        l_pair.tag.tag_id := dax_core_tags.CHECKSUM;
        l_pair.operator := dax_core_constants.OPERATOR_EQUAL;
        l_pair.value_kind := dax_protocol_types.c_value_integer;
        l_pair.integer_value := l_checksum;
        RETURN l_wire || dax_pair_codec.encode(l_pair, p_preamble, p_namespace_mapper);
    END encode;
END dax_message_codec;
/
SHOW ERRORS PACKAGE BODY dax_message_codec
