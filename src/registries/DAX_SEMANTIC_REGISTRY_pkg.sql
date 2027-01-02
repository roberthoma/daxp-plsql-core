-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Install after dax_registry_types, dax_reference_mapper, dax_frame_parser and dax_frame_codec.
CREATE OR REPLACE PACKAGE dax_semantic_registry AS
    SUBTYPE tag_registry_t IS dax_registry_types.tag_registry_t;

    -- Uses the same namespace mappings for input and output in this session.
    FUNCTION parse_frame(p_wire IN CLOB) RETURN dax_protocol_types.frame_t;
    FUNCTION encode_frame(p_frame IN dax_protocol_types.frame_t) RETURN CLOB;

    -- Resolves a namespace symbol using the current session's mapper.
    FUNCTION get_namespace_id(p_symbol IN VARCHAR2) RETURN dax_protocol_types.id_t;

    -- Registering the same tag preserves its attributes.
    PROCEDURE register_tag(
        p_tag IN dax_protocol_types.tag_t
    );

    -- Registers the tag if needed and replaces any pair for the same attribute tag.
    PROCEDURE put_tag_attribute(
        p_tag IN dax_protocol_types.tag_t,
        p_attribute IN dax_protocol_types.pair_t
    );

    FUNCTION is_tag_registered(
        p_tag IN dax_protocol_types.tag_t
    ) RETURN BOOLEAN;

    -- Returns an empty map for an unregistered tag.
    FUNCTION get_tag_attributes(
        p_tag IN dax_protocol_types.tag_t
    ) RETURN dax_registry_types.attribute_map_t;
    -- Returns a snapshot of the tags registered in this session.
    FUNCTION get_tag_registry RETURN tag_registry_t;
END dax_semantic_registry;
/
SHOW ERRORS PACKAGE dax_semantic_registry

CREATE OR REPLACE PACKAGE BODY dax_semantic_registry AS
    namespace_mapper dax_reference_mapper.mapper_t;
    g_tag_registry tag_registry_t;

    FUNCTION parse_frame(p_wire IN CLOB) RETURN dax_protocol_types.frame_t IS
    BEGIN
        RETURN dax_frame_parser.parseFrame(p_wire, namespace_mapper);
    END parse_frame;

    FUNCTION encode_frame(p_frame IN dax_protocol_types.frame_t) RETURN CLOB IS
    BEGIN
        RETURN dax_frame_codec.encode(p_frame, namespace_mapper);
    END encode_frame;

    FUNCTION get_namespace_id(p_symbol IN VARCHAR2) RETURN dax_protocol_types.id_t IS
    BEGIN
        RETURN dax_reference_mapper.getReferenceId(namespace_mapper, p_symbol);
    END get_namespace_id;

    FUNCTION tag_key(p_tag IN dax_protocol_types.tag_t)
        RETURN dax_registry_types.tag_key_t IS
    BEGIN
        IF p_tag.namespace_id IS NULL OR p_tag.namespace_id < 0 OR p_tag.tag_id IS NULL THEN
            raise_application_error(-20115, 'Tag requires a nonnegative namespace ID and a tag ID');
        END IF;
        RETURN TO_CHAR(p_tag.namespace_id, 'TM9') || ':' || TO_CHAR(p_tag.tag_id, 'TM9');
    END tag_key;

    PROCEDURE register_tag(
        p_tag IN dax_protocol_types.tag_t
    ) IS
        l_key CONSTANT dax_registry_types.tag_key_t := tag_key(p_tag);
        l_entry dax_registry_types.tag_entry_t;
    BEGIN
        IF NOT g_tag_registry.EXISTS(l_key) THEN
            g_tag_registry(l_key) := l_entry;
        END IF;
    END register_tag;

    PROCEDURE put_tag_attribute(
        p_tag IN dax_protocol_types.tag_t,
        p_attribute IN dax_protocol_types.pair_t
    ) IS
        l_key CONSTANT dax_registry_types.tag_key_t := tag_key(p_tag);
        l_attribute_key CONSTANT dax_registry_types.tag_key_t := tag_key(p_attribute.tag);
    BEGIN
        register_tag(p_tag);
        g_tag_registry(l_key).attributes(l_attribute_key) := p_attribute;
    END put_tag_attribute;

    FUNCTION is_tag_registered(
        p_tag IN dax_protocol_types.tag_t
    ) RETURN BOOLEAN IS
    BEGIN
        RETURN g_tag_registry.EXISTS(tag_key(p_tag));
    END is_tag_registered;

    FUNCTION get_tag_attributes(
        p_tag IN dax_protocol_types.tag_t
    ) RETURN dax_registry_types.attribute_map_t IS
        l_key CONSTANT dax_registry_types.tag_key_t := tag_key(p_tag);
        l_empty dax_registry_types.attribute_map_t;
    BEGIN
        IF g_tag_registry.EXISTS(l_key) THEN
            RETURN g_tag_registry(l_key).attributes;
        END IF;
        RETURN l_empty;
    END get_tag_attributes;
    FUNCTION get_tag_registry RETURN tag_registry_t IS
    BEGIN
        RETURN g_tag_registry;
    END get_tag_registry;
BEGIN
    dax_reference_mapper.initialize(namespace_mapper, dax_core_constants.START_IDX_NAMESPACE_MAPPER);
    dax_reference_mapper.registerPredefined(namespace_mapper,
        dax_core_constants.DAXP_NAMESPACE_TAG_PREFIX,
        dax_core_constants.DAXP_NAMESPACE_ID);
END dax_semantic_registry;
/
SHOW ERRORS PACKAGE BODY dax_semantic_registry
