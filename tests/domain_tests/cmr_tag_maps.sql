-- Example CRM tag definitions for the CUSTOMER table in CUSTOMERS_tab.sql.
-- Run after installing dax_semantic_collector.
SET SERVEROUTPUT ON
DECLARE
    c_crm_namespace_id CONSTANT dax_protocol_types.id_t := 101;
    c_customer_entity CONSTANT dax_protocol_types.id_t := 2000;
    c_customer_id CONSTANT dax_protocol_types.id_t := 2001;
    c_customer_first_name CONSTANT dax_protocol_types.id_t := 2002;
    c_customer_surname CONSTANT dax_protocol_types.id_t := 2003;
    c_customer_email CONSTANT dax_protocol_types.id_t := 2004;
    l_registry dax_semantic_registry.tag_registry_t;
    l_tag_key dax_registry_types.tag_key_t;


BEGIN
    dax_semantic_collector.define_tag(c_crm_namespace_id, c_customer_entity, 'CUSTOMER', dax_data_type.DT_ENTITY);
    dax_semantic_collector.define_tag(c_crm_namespace_id, c_customer_id, 'CUSTOMER_ID', dax_data_type.DT_INTEGER);  -- Example IDs fit DAXP INT.
    dax_semantic_collector.define_tag(c_crm_namespace_id, c_customer_first_name, 'FIRST_NAME', dax_data_type.DT_STRING);
    dax_semantic_collector.define_tag(c_crm_namespace_id, c_customer_surname, 'SUR_NAME', dax_data_type.DT_STRING);
    dax_semantic_collector.define_tag(c_crm_namespace_id, c_customer_email, 'EMAIL', dax_data_type.DT_STRING);

    l_registry := dax_semantic_registry.get_tag_registry;
    l_tag_key := l_registry.FIRST;
    WHILE l_tag_key IS NOT NULL LOOP
        DBMS_OUTPUT.PUT_LINE(l_tag_key || ' ' || l_registry(l_tag_key).attributes('0:11').text_value);
        l_tag_key := l_registry.NEXT(l_tag_key);
    END LOOP;
END;
/
