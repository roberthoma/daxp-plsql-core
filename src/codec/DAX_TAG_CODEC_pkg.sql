-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Install after dax_protocol_types, dax_core_constants, dax_reference_mapper
-- and dax_tag_parser.
CREATE OR REPLACE PACKAGE dax_tag_codec AS
    FUNCTION encode(
        p_tag IN dax_protocol_types.tag_t,
        p_app_namespace_id IN dax_protocol_types.id_t,
        p_namespace_mapper IN dax_reference_mapper.mapper_t,
        p_full_encode IN BOOLEAN DEFAULT FALSE
    ) RETURN dax_protocol_types.text_t;

    -- Register the core prefix '$' at ID 0 in the caller's mapper before decoding.
    FUNCTION decode(
        p_value IN dax_protocol_types.text_t,
        p_namespace_id IN dax_protocol_types.id_t,
        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t
    ) RETURN dax_protocol_types.tag_t;
END dax_tag_codec;
/
SHOW ERRORS PACKAGE dax_tag_codec

CREATE OR REPLACE PACKAGE BODY dax_tag_codec AS
    FUNCTION encode(
        p_tag IN dax_protocol_types.tag_t,
        p_app_namespace_id IN dax_protocol_types.id_t,
        p_namespace_mapper IN dax_reference_mapper.mapper_t,
        p_full_encode IN BOOLEAN DEFAULT FALSE
    ) RETURN dax_protocol_types.text_t IS
        l_prefix dax_reference_mapper.reference_t;
    BEGIN
        IF p_tag.namespace_id IS NULL OR p_tag.namespace_id < dax_core_constants.DAXP_NAMESPACE_ID
            OR p_tag.tag_id IS NULL THEN
            raise_application_error(-20110, 'Tag must have a valid namespace ID and a tag ID');
        END IF;

        IF p_tag.namespace_id = dax_core_constants.DAXP_NAMESPACE_ID THEN
            l_prefix := dax_core_constants.DAXP_NAMESPACE_TAG_PREFIX;
        ELSIF p_tag.namespace_id = p_app_namespace_id AND NOT p_full_encode THEN
            RETURN TO_CHAR(p_tag.tag_id, 'TM9');
        ELSE
            l_prefix := dax_reference_mapper.getReference(p_namespace_mapper, p_tag.namespace_id);
            IF l_prefix IS NULL THEN
                raise_application_error(-20110, 'No symbol registered for tag namespace '
                    || TO_CHAR(p_tag.namespace_id, 'TM9'));
            END IF;
        END IF;

        RETURN l_prefix || dax_core_constants.NAMESPACE_TAG_SEPARATOR || TO_CHAR(p_tag.tag_id, 'TM9');
    END encode;

    FUNCTION decode(
        p_value IN dax_protocol_types.text_t,
        p_namespace_id IN dax_protocol_types.id_t,
        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t
    ) RETURN dax_protocol_types.tag_t IS
    BEGIN
        RETURN dax_tag_parser.parseDaxTag(p_value, p_namespace_id, p_namespace_mapper);
    END decode;
END dax_tag_codec;
/
SHOW ERRORS PACKAGE BODY dax_tag_codec
