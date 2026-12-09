-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
CREATE OR REPLACE PACKAGE dax_tag_parser AS
    -- Compatibility aliases: all consumers share the protocol model types.
    SUBTYPE tag_t IS dax_protocol_types.tag_t;
    SUBTYPE tag_list_t IS dax_protocol_types.tag_list_t;

    -- -- Java-compatible zero-based start, exclusive end (Oracle character positions).
    -- FUNCTION parseIntFromSequence(p_seq VARCHAR2, p_start PLS_INTEGER,
    --                               p_end PLS_INTEGER) RETURN PLS_INTEGER;
    -- The caller owns namespace state, equivalent to the Java constructor mapper.
    FUNCTION parseDaxTag(p_tag_str VARCHAR2, p_msg_namespace_id PLS_INTEGER,
                        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t)
        RETURN tag_t;
    FUNCTION parseDaxTagList(p_tag_list_str VARCHAR2, p_msg_namespace_id PLS_INTEGER,
                            p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t)
        RETURN tag_list_t;
END dax_tag_parser;
/
SHOW ERRORS PACKAGE dax_tag_parser
