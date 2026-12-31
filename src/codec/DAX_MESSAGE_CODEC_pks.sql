-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Install after dax_pair_codec, dax_tag_codec and dax_parser_wire.
CREATE OR REPLACE PACKAGE dax_message_codec AS
    -- Encodes one message with zero or one unindexed body block.
    FUNCTION encode(
        p_message IN dax_protocol_types.message_t,
        p_preamble IN dax_protocol_types.preamble_t,
        p_namespace_mapper IN dax_reference_mapper.mapper_t
    ) RETURN CLOB;
END dax_message_codec;
/
SHOW ERRORS PACKAGE dax_message_codec
