-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Install after dax_semantic_collector.
CREATE OR REPLACE PACKAGE customer_daxp_reg AS
    -- Call once after connecting to trigger package initialization.
    PROCEDURE initialize;
END customer_daxp_reg;
/
SHOW ERRORS PACKAGE customer_daxp_reg

CREATE OR REPLACE PACKAGE BODY customer_daxp_reg AS
    c_crm_namespace_id CONSTANT dax_protocol_types.id_t := 101;
    c_customer_entity CONSTANT dax_protocol_types.id_t := 2000;
    c_customer_id CONSTANT dax_protocol_types.id_t := 2001;
    c_customer_first_name CONSTANT dax_protocol_types.id_t := 2002;
    c_customer_surname CONSTANT dax_protocol_types.id_t := 2003;
    c_customer_email CONSTANT dax_protocol_types.id_t := 2004;

    PROCEDURE initialize IS
    BEGIN
        NULL; -- The first call runs the package initialization block.
    END initialize;
BEGIN
    dax_semantic_collector.define_tag(c_crm_namespace_id, c_customer_entity, 'CUSTOMER', dax_data_type.DT_ENTITY);
    dax_semantic_collector.define_tag(c_crm_namespace_id, c_customer_id, 'CUSTOMER_ID', dax_data_type.DT_INTEGER);  -- Example IDs fit DAXP INT.
    dax_semantic_collector.define_tag(c_crm_namespace_id, c_customer_first_name, 'FIRST_NAME', dax_data_type.DT_STRING);
    dax_semantic_collector.define_tag(c_crm_namespace_id, c_customer_surname, 'SUR_NAME', dax_data_type.DT_STRING);
    dax_semantic_collector.define_tag(c_crm_namespace_id, c_customer_email, 'EMAIL', dax_data_type.DT_STRING);
END customer_daxp_reg;
/
SHOW ERRORS PACKAGE BODY customer_daxp_reg
