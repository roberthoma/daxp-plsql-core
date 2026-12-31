-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Install after the shared model, core constants and tags, tag parser and tag codec.
CREATE OR REPLACE PACKAGE dax_pair_codec AS
    -- Encodes one complete wire pair, including its terminating separator.
    FUNCTION encode(
        p_pair IN dax_protocol_types.pair_t,
        p_preamble IN dax_protocol_types.preamble_t,
        p_namespace_mapper IN dax_reference_mapper.mapper_t
    ) RETURN dax_protocol_types.text_t;

    -- The caller supplies the parsed tag and the already-unescaped value.
    FUNCTION decode(
        p_tag IN dax_protocol_types.tag_t,
        p_value IN dax_protocol_types.text_t,
        p_operator IN dax_protocol_types.operator_t,
        p_namespace_id IN dax_protocol_types.id_t,
        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t
    ) RETURN dax_protocol_types.pair_t;
END dax_pair_codec;
/
SHOW ERRORS PACKAGE dax_pair_codec
