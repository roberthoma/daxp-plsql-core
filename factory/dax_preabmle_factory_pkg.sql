-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Install after dax_protocol_types and dax_core_constants.
CREATE OR REPLACE PACKAGE dax_preamble_factory AS
    FUNCTION create_preamble(
        p_namespace_id IN dax_protocol_types.id_t,
        p_encoding IN dax_protocol_types.text_t DEFAULT 'UTF-8'
    ) RETURN dax_protocol_types.preamble_t;

    FUNCTION create_response_preamble(
        p_request IN dax_protocol_types.frame_t,
        p_namespace_id IN dax_protocol_types.id_t,
        p_encoding IN dax_protocol_types.text_t DEFAULT 'UTF-8'
    ) RETURN dax_protocol_types.preamble_t;
END dax_preamble_factory;
/
SHOW ERRORS PACKAGE dax_preamble_factory

CREATE OR REPLACE PACKAGE BODY dax_preamble_factory AS
    FUNCTION create_preamble(
        p_namespace_id IN dax_protocol_types.id_t,
        p_encoding IN dax_protocol_types.text_t DEFAULT 'UTF-8'
    ) RETURN dax_protocol_types.preamble_t IS
        l_preamble dax_protocol_types.preamble_t;
    BEGIN
        l_preamble.protocol_version := dax_core_constants.PROTOCOL_VERSION;
        l_preamble.pair_separator := dax_core_constants.DEFAULT_PAIR_SEPARATOR;
        l_preamble.namespace_id := p_namespace_id;
        l_preamble.encoding := p_encoding;
        RETURN l_preamble;
    END create_preamble;

    FUNCTION create_response_preamble(
        p_request IN dax_protocol_types.frame_t,
        p_namespace_id IN dax_protocol_types.id_t,
        p_encoding IN dax_protocol_types.text_t DEFAULT 'UTF-8'
    ) RETURN dax_protocol_types.preamble_t IS
        l_preamble dax_protocol_types.preamble_t;
    BEGIN
        l_preamble := create_preamble(p_namespace_id, p_encoding);
        l_preamble.pair_separator := p_request.preamble.pair_separator;
        RETURN l_preamble;
    END create_response_preamble;
END dax_preamble_factory;
/
SHOW ERRORS PACKAGE BODY dax_preamble_factory
