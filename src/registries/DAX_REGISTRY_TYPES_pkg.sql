-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Install after dax_protocol_types.
CREATE OR REPLACE PACKAGE dax_registry_types AS
    SUBTYPE tag_key_t IS dax_protocol_types.tag_key_t;
    SUBTYPE attribute_map_t IS dax_protocol_types.pair_map_t;

    TYPE tag_entry_t IS RECORD (
        attributes attribute_map_t
    );

    -- Both levels use the canonical namespace_id:tag_id key.
    -- The outer key identifies the registered tag. The inner key identifies
    -- an attribute tag, and its pair holds the typed attribute value.
    TYPE tag_registry_t IS TABLE OF tag_entry_t INDEX BY tag_key_t;
END dax_registry_types;
/
SHOW ERRORS PACKAGE dax_registry_types
