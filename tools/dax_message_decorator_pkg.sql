-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Install after dax_core_constants and dax_core_tags.
CREATE OR REPLACE PACKAGE dax_message_decorator AS
    -- Formats raw DAXP text for display.
    FUNCTION decorate(p_message IN CLOB) RETURN CLOB;
END dax_message_decorator;
/
SHOW ERRORS PACKAGE dax_message_decorator

CREATE OR REPLACE PACKAGE BODY dax_message_decorator AS
    FUNCTION core_tag_marker(p_tag_id IN dax_core_tags.tag_id_t) RETURN VARCHAR2 IS
    BEGIN
        RETURN dax_core_constants.DAXP_NAMESPACE_TAG_PREFIX
            || dax_core_constants.NAMESPACE_TAG_SEPARATOR
            || TO_CHAR(p_tag_id, 'TM9')
            || dax_core_constants.OPERATOR_EQUAL;
    END core_tag_marker;

    FUNCTION decorate(p_message IN CLOB) RETURN CLOB IS
        c_newline CONSTANT VARCHAR2(1) := CHR(10);
        l_message CLOB := p_message;
        l_marker VARCHAR2(32);
    BEGIN
        l_marker := core_tag_marker(dax_core_tags.MSG_TYPE);
        l_message := REPLACE(l_message, l_marker, c_newline || l_marker);
        l_marker := core_tag_marker(dax_core_tags.BLOCK_INDEX);
        l_message := REPLACE(l_message, l_marker, c_newline || l_marker);
        l_marker := core_tag_marker(dax_core_tags.CHECKSUM);
        l_message := REPLACE(l_message, l_marker, c_newline || l_marker);
        l_marker := core_tag_marker(dax_core_tags.COLLECTION_BULK_DATA);
        l_message := REPLACE(l_message, l_marker, l_marker || c_newline);

        l_message := REPLACE(l_message,
            dax_core_constants.END_OF_MEDIUM || dax_core_constants.SEPARATOR_FILE,
            '<EM><FS>' || c_newline);
        l_message := REPLACE(l_message, dax_core_constants.SEPARATOR_FILE, '<FS>');
        l_message := REPLACE(l_message, dax_core_constants.SEPARATOR_GROUP, '<GS>');
        l_message := REPLACE(l_message, dax_core_constants.SEPARATOR_RECORD, '<RS>' || c_newline);
        l_message := REPLACE(l_message, dax_core_constants.SEPARATOR_UNIT, '<US>');
        l_message := REPLACE(l_message, dax_core_constants.END_OF_MEDIUM, '<EM>');
        RETURN REPLACE(l_message, dax_core_constants.DEFAULT_PAIR_SEPARATOR, '<SOH>');
    END decorate;
END dax_message_decorator;
/
SHOW ERRORS PACKAGE BODY dax_message_decorator
