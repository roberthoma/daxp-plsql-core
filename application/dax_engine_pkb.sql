CREATE OR REPLACE PACKAGE BODY dax_engine AS
    namespace_mapper dax_reference_mapper.mapper_t;
    req_frame dax_protocol_types.frame_t;
    resp_frame dax_protocol_types.frame_t;

    PROCEDURE execute(
        p_request  IN  CLOB,
        p_response OUT CLOB
    ) IS
      
      refId dax_reference_mapper.reference_id_t;
    BEGIN
        p_response := NULL;

        -- TODO: Parse the incoming DAXP frame.
        -- TODO: Execute its messages.
        -- TODO: Encode the response DAXP frame.

       req_frame := dax_frame_parser.parseFrame(p_request, namespace_mapper);


        refId := req_frame.preamble.namespace_id;                        

        resp_frame.preamble := dax_preamble_factory.create_response_preamble(req_frame, refId);

        resp_frame.messages.EXTEND;
        resp_frame.messages(1) := dax_message_factory.ok_message;

        p_response := 'DAXP{NSID='||refId||' NS='|| 
            dax_reference_mapper.getReference(namespace_mapper, refId)||'}';


    END execute;
BEGIN 
    dax_reference_mapper.initialize(namespace_mapper, dax_core_constants.START_IDX_NAMESPACE_MAPPER);
    dax_reference_mapper.registerPredefined(namespace_mapper, 
                                            dax_core_constants.DAXP_NAMESPACE_TAG_PREFIX, 
                                            dax_core_constants.DAXP_NAMESPACE_ID);
END dax_engine;
/