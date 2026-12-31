-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Install after dax_protocol_types, dax_core_constants, dax_reference_mapper
-- and dax_preamble_parser.
CREATE OR REPLACE PACKAGE dax_preamble_codec AS
    FUNCTION encode(
        p_preamble IN dax_protocol_types.preamble_t,
        p_namespace_mapper IN dax_reference_mapper.mapper_t
    ) RETURN dax_protocol_types.text_t;

    FUNCTION decode(
        p_wire IN CLOB,
        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t
    ) RETURN dax_protocol_types.preamble_t;
END dax_preamble_codec;
/
SHOW ERRORS PACKAGE dax_preamble_codec
