-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Install after dax_preamble_codec and dax_message_codec.
CREATE OR REPLACE PACKAGE dax_frame_codec AS
    -- Derives MQ from the message list and preserves message order.
    FUNCTION encode(
        p_frame IN dax_protocol_types.frame_t,
        p_namespace_mapper IN dax_reference_mapper.mapper_t
    ) RETURN CLOB;
END dax_frame_codec;
/
SHOW ERRORS PACKAGE dax_frame_codec
