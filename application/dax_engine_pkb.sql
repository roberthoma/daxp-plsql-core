CREATE OR REPLACE PACKAGE BODY dax_engine AS
    l_mapper dax_reference_mapper.mapper_t;

    PROCEDURE execute(
        p_request  IN  CLOB,
        p_response OUT CLOB
    ) IS
    BEGIN
        p_response := NULL;

        -- TODO: Parse the incoming DAXP frame.
        -- TODO: Execute its messages.
        -- TODO: Encode the response DAXP frame.
        p_response := 'DAXP{V=0.8beta|EN=UTF-8|NS=ABC}'||
                                '$:1=$:DM.INST|$:3=3|'||
                        '$:4=1|$:5=S|$:15=DAXP|$:107=$|$:12=Data & Attribute eXchange Protocol|'||
                        '$:4=2|$:5=S|$:15=BASE|$:107=ABC|$:12=Base test Config|'||
                        '$:4=3|$:5=T|$:6=1001|$:227=STR|$:211=Y|$:20=COL|$:214=Y|$:215=Y|$:11=TestEnum|'||
                        '$:9=223|';

    END execute;
BEGIN 
    dax_reference_mapper.initialize(l_mapper, dax_core_constants.START_IDX_NAMESPACE_MAPPER);
    dax_reference_mapper.registerPredefined(l_mapper, 
                                            dax_core_constants.DAXP_NAMESPACE_TAG_PREFIX, 
                                            dax_core_constants.DAXP_NAMESPACE_ID);
END dax_engine;
/