-- Run as the schema owner after installing CUSTOMER_HANDLER_pkg.sql.
-- Run once per Oracle session before using the customer routes in dax_engine.
BEGIN
    -- dax_handler_registry.register_handler(
    --     customer_handler.c_get_request, 'CUSTOMER_HANDLER', 'GET'
    -- );
    dax_handler_registry.register_handler(
        customer_handler.c_update_request, 'CUSTOMER_HANDLER', 'UPDATE_CUSTOMER'
    );
END;
/
