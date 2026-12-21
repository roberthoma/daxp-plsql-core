-- Install dax_handler_registry before compiling this package body.
CREATE OR REPLACE PACKAGE BODY dax_engine AS
    namespace_mapper dax_reference_mapper.mapper_t;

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
        l_request := dax_frame_parser.parseFrame(p_request, namespace_mapper);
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
        p_response := dax_frame_codec.encode(l_response, namespace_mapper);
    END execute;
BEGIN
    dax_reference_mapper.initialize(namespace_mapper, dax_core_constants.START_IDX_NAMESPACE_MAPPER);
    dax_reference_mapper.registerPredefined(namespace_mapper,
        dax_core_constants.DAXP_NAMESPACE_TAG_PREFIX,
        dax_core_constants.DAXP_NAMESPACE_ID);
END dax_engine;
/
SHOW ERRORS PACKAGE BODY dax_engine
