-- Install dax_handler_registry and dax_semantic_registry before compiling this package body.
CREATE OR REPLACE PACKAGE BODY dax_engine AS
    PROCEDURE execute(
        p_request  IN  CLOB,
        p_response OUT CLOB
    ) IS
        l_request dax_protocol_types.frame_t;
        l_response dax_protocol_types.frame_t;
        l_namespace_id dax_protocol_types.id_t := dax_core_constants.DAXP_NAMESPACE_ID;
        l_default_separator dax_protocol_types.operator_t := dax_core_constants.DEFAULT_PAIR_SEPARATOR;
        l_separator dax_protocol_types.operator_t;
    BEGIN
        l_request := dax_semantic_registry.parse_frame(p_request);
        IF l_request.preamble.namespace_id >= 0 THEN
            l_namespace_id := l_request.preamble.namespace_id;
        END IF;

        l_separator := l_request.preamble.pair_separator;
        -- Core tag names and the decimal checksum must stay intact on the wire.
        IF l_separator IS NULL OR INSTR('0123456789'
            || dax_core_constants.DAXP_NAMESPACE_TAG_PREFIX
            || dax_core_constants.NAMESPACE_TAG_SEPARATOR
            || dax_core_constants.OPERATOR_EQUAL
            || dax_core_constants.ESCAPE_CHAR, l_separator) > 0 
        THEN
            l_request.preamble.pair_separator := l_default_separator;
        END IF;

        l_response.preamble := dax_preamble_factory.create_response_preamble(l_request, l_namespace_id);
        dax_handler_registry.execute(l_request, l_response);
        p_response := dax_semantic_registry.encode_frame(l_response);
    END execute;
END dax_engine;
/
SHOW ERRORS PACKAGE BODY dax_engine
