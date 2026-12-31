-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
CREATE OR REPLACE PACKAGE BODY dax_preamble_codec AS
    FUNCTION encode(
        p_preamble IN dax_protocol_types.preamble_t,
        p_namespace_mapper IN dax_reference_mapper.mapper_t
    ) RETURN dax_protocol_types.text_t IS
        l_fields dax_protocol_types.text_t;
        l_namespace dax_reference_mapper.reference_t;
        l_separator dax_protocol_types.operator_t := p_preamble.pair_separator;

        PROCEDURE append_field(p_tag IN VARCHAR2, p_value IN VARCHAR2) IS
        BEGIN
            IF p_value IS NULL THEN
                RETURN;
            END IF;
            IF INSTR(p_value, dax_core_constants.PREAMBLE_PAIR_SEPARATOR) > 0
                OR INSTR(p_value, dax_core_constants.PREAMBLE_CLOSING_BRACE) > 0 THEN
                raise_application_error(-20112, 'Invalid delimiter in preamble field ' || p_tag);
            END IF;
            IF l_fields IS NOT NULL THEN
                l_fields := l_fields || dax_core_constants.PREAMBLE_PAIR_SEPARATOR;
            END IF;
            l_fields := l_fields || p_tag || dax_core_constants.OPERATOR_EQUAL || p_value;
        END append_field;
    BEGIN
        IF TRIM(p_preamble.protocol_version) IS NULL THEN
            raise_application_error(-20112, 'Preamble protocol version is required');
        END IF;
        IF l_separator IS NULL OR ASCII(l_separator) > 127
            OR l_separator = dax_core_constants.ESCAPE_CHAR THEN
            raise_application_error(-20112, 'Invalid preamble pair separator');
        END IF;

        append_field('V', p_preamble.protocol_version);
        append_field('EN', p_preamble.encoding);
        IF p_preamble.namespace_id >= 0 THEN
            l_namespace := dax_reference_mapper.getReference(p_namespace_mapper, p_preamble.namespace_id);
            IF l_namespace IS NULL THEN
                raise_application_error(-20112, 'No symbol registered for preamble namespace '
                    || TO_CHAR(p_preamble.namespace_id, 'TM9'));
            END IF;
            append_field('NS', l_namespace);
        END IF;
        IF p_preamble.msg_cnt > 1 THEN
            append_field('MQ', TO_CHAR(p_preamble.msg_cnt, 'TM9'));
        END IF;
        IF dax_core_constants.DEFAULT_PAIR_SEPARATOR IS NULL
            OR l_separator <> dax_core_constants.DEFAULT_PAIR_SEPARATOR THEN
            append_field('PS', '0x' || TO_CHAR(ASCII(l_separator), 'FMXX'));
        END IF;

        RETURN dax_core_constants.DAXP_SYMBOL || dax_core_constants.PREAMBLE_OPENING_BRACE
            || l_fields || dax_core_constants.PREAMBLE_CLOSING_BRACE;
    END encode;

    FUNCTION decode(
        p_wire IN CLOB,
        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t
    ) RETURN dax_protocol_types.preamble_t IS
    BEGIN
        RETURN dax_preamble_parser.parse_preamble(p_wire, p_namespace_mapper);
    END decode;
END dax_preamble_codec;
/
SHOW ERRORS PACKAGE BODY dax_preamble_codec
