-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
CREATE OR REPLACE PACKAGE BODY dax_pair_codec AS
    PROCEDURE validate_operator(p_operator IN dax_protocol_types.operator_t) IS
    BEGIN
        IF p_operator IS NULL OR p_operator NOT IN (
            dax_core_constants.OPERATOR_EQUAL, dax_core_constants.OPERATOR_REFERENCE,
            dax_core_constants.OPERATOR_ACTION
        ) THEN
            raise_application_error(-20111, 'Invalid DAXP pair operator');
        END IF;
    END validate_operator;

    FUNCTION encode(
        p_pair IN dax_protocol_types.pair_t,
        p_preamble IN dax_protocol_types.preamble_t,
        p_namespace_mapper IN dax_reference_mapper.mapper_t
    ) RETURN dax_protocol_types.text_t IS
        l_separator dax_protocol_types.operator_t := p_preamble.pair_separator;
        l_escape CONSTANT dax_protocol_types.operator_t := dax_core_constants.ESCAPE_CHAR;
        l_value dax_protocol_types.text_t;
        l_tag dax_protocol_types.text_t;
        l_index PLS_INTEGER;
    BEGIN
        validate_operator(p_pair.operator);
        IF l_separator IS NULL OR l_separator = l_escape THEN
            raise_application_error(-20111, 'Invalid DAXP pair separator');
        END IF;

        CASE p_pair.value_kind
            WHEN dax_protocol_types.c_value_text THEN l_value := p_pair.text_value;
            WHEN dax_protocol_types.c_value_integer THEN l_value := TO_CHAR(p_pair.integer_value, 'TM9');
            WHEN dax_protocol_types.c_value_number THEN
                l_value := TO_CHAR(p_pair.number_value, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,''');
            WHEN dax_protocol_types.c_value_boolean THEN
                l_value := CASE WHEN p_pair.boolean_value THEN 'Y'
                    WHEN NOT p_pair.boolean_value THEN 'N' END;
            WHEN dax_protocol_types.c_value_datatype THEN l_value := p_pair.datatype_value;
            WHEN dax_protocol_types.c_value_tag THEN
                l_value := dax_tag_codec.encode(p_pair.tag_value, p_preamble.namespace_id, p_namespace_mapper);
            WHEN dax_protocol_types.c_value_tag_set THEN
                l_index := p_pair.tag_set_value.FIRST;
                WHILE l_index IS NOT NULL LOOP
                    IF l_value IS NOT NULL THEN
                        l_value := l_value || dax_core_constants.TAG_LIST_SEPARATOR;
                    END IF;
                    l_value := l_value || dax_tag_codec.encode(
                        p_pair.tag_set_value(l_index), p_preamble.namespace_id, p_namespace_mapper
                    );
                    l_index := p_pair.tag_set_value.NEXT(l_index);
                END LOOP;
            ELSE
                raise_application_error(-20111, 'Unknown DAXP pair value kind');
        END CASE;

        l_tag := dax_tag_codec.encode(p_pair.tag, p_preamble.namespace_id, p_namespace_mapper);
        l_value := REPLACE(REPLACE(l_value, l_escape, l_escape || l_escape),
                           l_separator, l_escape || l_separator);
        RETURN l_tag || p_pair.operator || l_value || l_separator;
    END encode;

    FUNCTION decode(
        p_tag IN dax_protocol_types.tag_t,
        p_value IN dax_protocol_types.text_t,
        p_operator IN dax_protocol_types.operator_t,
        p_namespace_id IN dax_protocol_types.id_t,
        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t
    ) RETURN dax_protocol_types.pair_t IS
        l_pair dax_protocol_types.pair_t;
        l_tags dax_protocol_types.tag_list_t;
        TYPE seen_tags_t IS TABLE OF BOOLEAN INDEX BY VARCHAR2(23);
        l_seen seen_tags_t;
        l_key dax_protocol_types.tag_key_t;
    BEGIN
        validate_operator(p_operator);
        l_pair.tag := p_tag;
        IF p_tag.namespace_id = dax_core_constants.DAXP_NAMESPACE_ID
            AND p_tag.tag_id = dax_core_tags.REQ_FIELD_LIST THEN
            l_pair.value_kind := dax_protocol_types.c_value_tag_set;
            l_tags := dax_tag_parser.parseDaxTagList(p_value, p_namespace_id, p_namespace_mapper);
            FOR i IN 1 .. l_tags.COUNT LOOP
                l_key := TO_CHAR(l_tags(i).namespace_id, 'TM9')
                    || dax_core_constants.NAMESPACE_TAG_SEPARATOR || TO_CHAR(l_tags(i).tag_id, 'TM9');
                IF NOT l_seen.EXISTS(l_key) THEN
                    l_seen(l_key) := TRUE;
                    l_pair.tag_set_value.EXTEND;
                    l_pair.tag_set_value(l_pair.tag_set_value.LAST) := l_tags(i);
                END IF;
            END LOOP;
        ELSE
            l_pair.operator := p_operator;
            l_pair.text_value := p_value;
        END IF;
        RETURN l_pair;
    END decode;
END dax_pair_codec;
/
SHOW ERRORS PACKAGE BODY dax_pair_codec
