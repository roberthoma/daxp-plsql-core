-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
CREATE OR REPLACE PACKAGE dax_protocol_types AS
    -- Shared PL/SQL model types. Validation and conversion belong to codecs.
    SUBTYPE id_t IS PLS_INTEGER;
    SUBTYPE text_t IS VARCHAR2(32767);
    SUBTYPE operator_t IS VARCHAR2(1 CHAR);
    SUBTYPE tag_key_t IS VARCHAR2(23);

    TYPE tag_t IS RECORD (
        namespace_id id_t,
        tag_id id_t
    );
    -- Ordered lists; initialized empty in records below. Indexes begin at 1.
    TYPE tag_list_t IS TABLE OF tag_t;
    TYPE id_list_t IS TABLE OF id_t;

    -- Discriminator for DaxPair<T>. Only the matching value field is meaningful.
    c_value_text     CONSTANT VARCHAR2(8) := 'TEXT';
    c_value_integer  CONSTANT VARCHAR2(8) := 'INTEGER';
    c_value_number   CONSTANT VARCHAR2(8) := 'NUMBER';
    c_value_boolean  CONSTANT VARCHAR2(8) := 'BOOLEAN';
    c_value_tag      CONSTANT VARCHAR2(8) := 'TAG';
    c_value_tag_set  CONSTANT VARCHAR2(8) := 'TAG_SET';
    c_value_datatype CONSTANT VARCHAR2(8) := 'DATATYPE';

    TYPE pair_t IS RECORD (
        tag tag_t,
        operator operator_t := '=',
        value_kind VARCHAR2(8) := 'TEXT',
        text_value text_t,
        integer_value id_t,
        number_value NUMBER,
        boolean_value BOOLEAN,
        tag_value tag_t,
        tag_set_value tag_list_t := tag_list_t(),
        datatype_value VARCHAR2(32767)
    );
    TYPE pair_list_t IS TABLE OF pair_t;
    -- Canonical key: namespace_id || ':' || tag_id, decimal ASCII, no padding.
    -- For example '0:1'. Use this same convention for both maps below.
    TYPE pair_map_t IS TABLE OF pair_t INDEX BY VARCHAR2(23);
    TYPE block_reference_map_t IS TABLE OF id_list_t INDEX BY VARCHAR2(23);

    TYPE preamble_t IS RECORD (
        pair_separator operator_t := CHR(1),
        protocol_version text_t := '0.8beta', -- DaxNamespaceConfig.PROTOCOL_VERSION
        msg_cnt PLS_INTEGER := -1,
        encoding text_t, -- DaxCharacterEncoding canonical name; Java default is null
        namespace_id id_t := -1
    );

    TYPE head_t IS RECORD (
        pairs pair_map_t
    );
    TYPE block_t IS RECORD (
        pairs pair_map_t,
        references_by_tag block_reference_map_t
    );
    -- Preserve Java's zero-based block IDs, including references to other blocks.
    TYPE block_map_t IS TABLE OF block_t INDEX BY PLS_INTEGER;
    TYPE body_t IS RECORD (
        blocks block_map_t,
        current_block_idx PLS_INTEGER := -1
    );
    TYPE trailer_t IS RECORD (
        pairs pair_map_t
    );
    TYPE message_t IS RECORD (
        head head_t,
        body body_t,
        trailer trailer_t
    );
    TYPE message_list_t IS TABLE OF message_t;
    TYPE frame_t IS RECORD (
        preamble preamble_t,
        messages message_list_t := message_list_t()
    );
END dax_protocol_types;
/
SHOW ERRORS PACKAGE dax_protocol_types
