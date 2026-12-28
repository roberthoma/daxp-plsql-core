-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Install after dax_semantic_registry, dax_core_constants and dax_core_tags.
CREATE OR REPLACE PACKAGE dax_semantic_collector AS
    PROCEDURE define_tag(
        p_namespace_id IN dax_protocol_types.id_t,
        p_tag_id IN dax_protocol_types.id_t,
        p_name IN VARCHAR2,
        p_data_type IN VARCHAR2 DEFAULT NULL
    );
END dax_semantic_collector;
/
SHOW ERRORS PACKAGE dax_semantic_collector

CREATE OR REPLACE PACKAGE BODY dax_semantic_collector AS
    PROCEDURE define_tag(
        p_namespace_id IN dax_protocol_types.id_t,
        p_tag_id IN dax_protocol_types.id_t,
        p_name IN VARCHAR2,
        p_data_type IN VARCHAR2 DEFAULT NULL
    ) IS
        l_tag dax_protocol_types.tag_t;
        l_attribute dax_protocol_types.pair_t;
    BEGIN
        l_tag.namespace_id := p_namespace_id;
        l_tag.tag_id := p_tag_id;
        l_attribute.tag.namespace_id := dax_core_constants.DAXP_NAMESPACE_ID;
        l_attribute.tag.tag_id := dax_core_tags.ENTRY_NAME;
        l_attribute.text_value := p_name;
        dax_semantic_registry.put_tag_attribute(l_tag, l_attribute);

        IF p_data_type IS NOT NULL THEN
            l_attribute.tag.tag_id := dax_core_tags.ATR_DATA_TYPE;
            l_attribute.value_kind := dax_protocol_types.c_value_datatype;
            l_attribute.text_value := NULL;
            l_attribute.datatype_value := p_data_type;
            dax_semantic_registry.put_tag_attribute(l_tag, l_attribute);
        END IF;
    END define_tag;
END dax_semantic_collector;
/
SHOW ERRORS PACKAGE BODY dax_semantic_collector
