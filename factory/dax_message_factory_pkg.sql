-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Install after dax_protocol_types, dax_core_constants and dax_core_tags.
CREATE OR REPLACE PACKAGE dax_message_factory AS
    FUNCTION ok_message RETURN dax_protocol_types.message_t;
END dax_message_factory;
/
SHOW ERRORS PACKAGE dax_message_factory

CREATE OR REPLACE PACKAGE BODY dax_message_factory AS
    FUNCTION core_tag_key(p_tag_id IN dax_protocol_types.id_t)
        RETURN dax_protocol_types.tag_key_t IS
    BEGIN
        RETURN TO_CHAR(dax_core_constants.DAXP_NAMESPACE_ID, 'TM9')
            || dax_core_constants.NAMESPACE_TAG_SEPARATOR || TO_CHAR(p_tag_id, 'TM9');
    END core_tag_key;

    FUNCTION ok_message RETURN dax_protocol_types.message_t IS
        l_message dax_protocol_types.message_t;
        l_type_pair dax_protocol_types.pair_t;
        l_zero_pair dax_protocol_types.pair_t;
    BEGIN
        l_type_pair.tag.namespace_id := dax_core_constants.DAXP_NAMESPACE_ID;
        l_type_pair.tag.tag_id := dax_core_tags.MSG_TYPE;
        l_type_pair.text_value := dax_core_constants.DAXP_NAMESPACE_TAG_PREFIX
            || dax_core_constants.NAMESPACE_TAG_SEPARATOR || 'OK';
        l_message.head.pairs(core_tag_key(l_type_pair.tag.tag_id)) := l_type_pair;

        l_zero_pair.tag.namespace_id := dax_core_constants.DAXP_NAMESPACE_ID;
        l_zero_pair.tag.tag_id := dax_core_tags.MSG_BLOCK_QUANTITY;
        l_zero_pair.value_kind := dax_protocol_types.c_value_integer;
        l_zero_pair.integer_value := 0;
        l_message.head.pairs(core_tag_key(l_zero_pair.tag.tag_id)) := l_zero_pair;

        -- The encoder computes the wire checksum. A new message starts at zero.
        l_zero_pair.tag.tag_id := dax_core_tags.CHECKSUM;
        l_message.trailer.pairs(core_tag_key(l_zero_pair.tag.tag_id)) := l_zero_pair;
        RETURN l_message;
    END ok_message;
END dax_message_factory;
/
SHOW ERRORS PACKAGE BODY dax_message_factory
