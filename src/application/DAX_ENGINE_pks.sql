CREATE OR REPLACE PACKAGE dax_engine AS

    PROCEDURE execute(
        p_request  IN  CLOB,
        p_response OUT CLOB
    );

END dax_engine;
/