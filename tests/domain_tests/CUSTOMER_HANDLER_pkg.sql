-- Install after the DAXP core packages and CUSTOMERS_tab.sql.
CREATE OR REPLACE PACKAGE customer_handler AS
    c_get_request CONSTANT VARCHAR2(16) := 'CRM:CUSTOMER.GET';

    PROCEDURE get(
        p_request IN dax_protocol_types.message_t,
        p_response IN OUT NOCOPY dax_protocol_types.frame_t
    );

    c_update_request CONSTANT VARCHAR2(19) := 'CRM:CUSTOMER.UPDATE';

    PROCEDURE update_customer(
        p_request IN dax_protocol_types.message_t,
        p_response IN OUT NOCOPY dax_protocol_types.frame_t
    );

    -- Adapter for dax_handler_registry.register_handler.
    PROCEDURE handle_get(
        p_request IN dax_protocol_types.message_t,
        p_response OUT dax_protocol_types.message_t
    );
END customer_handler;
/
SHOW ERRORS PACKAGE customer_handler

CREATE OR REPLACE PACKAGE BODY customer_handler AS
    FUNCTION require_customer_id(
        p_request IN dax_protocol_types.message_t,
        p_expected_type IN VARCHAR2,
        p_namespace_id IN dax_protocol_types.id_t
    ) RETURN PLS_INTEGER IS
        c_customer_id CONSTANT dax_protocol_types.id_t := 2001;
        l_id_key CONSTANT dax_protocol_types.tag_key_t := TO_CHAR(p_namespace_id, 'TM9') || ':' || TO_CHAR(c_customer_id, 'TM9');
        l_id_pair dax_protocol_types.pair_t;
    BEGIN
        IF NOT p_request.head.pairs.EXISTS('0:1')
            OR NVL(p_request.head.pairs('0:1').text_value, '?') <> p_expected_type THEN
            raise_application_error(-20120, 'Expected ' || p_expected_type);
        END IF;
        IF NOT p_request.body.blocks.EXISTS(0)
            OR NOT p_request.body.blocks(0).pairs.EXISTS(l_id_key) THEN
            raise_application_error(-20120, 'Missing customer ID in tag ' || l_id_key);
        END IF;

        l_id_pair := p_request.body.blocks(0).pairs(l_id_key);
        IF l_id_pair.operator IS NULL OR l_id_pair.operator <> dax_core_constants.OPERATOR_EQUAL THEN
            raise_application_error(-20120, 'Customer ID requires an assignment');
        END IF;
        IF l_id_pair.value_kind = dax_protocol_types.c_value_integer AND l_id_pair.integer_value IS NOT NULL THEN
            RETURN l_id_pair.integer_value;
        ELSE
            RETURN dax_parser_wire.parse_integer(l_id_pair.text_value, 'CUSTOMER_ID');
        END IF;
    END require_customer_id;

    PROCEDURE get(
        p_request IN dax_protocol_types.message_t,
        p_response IN OUT NOCOPY dax_protocol_types.frame_t
    ) IS
        l_namespace_id CONSTANT dax_protocol_types.id_t := dax_semantic_registry.get_namespace_id('CRM');
        l_customer_id PLS_INTEGER;
        l_customer customer%ROWTYPE;
        l_reply dax_protocol_types.message_t;
        l_block dax_protocol_types.block_t;

        PROCEDURE put_text(p_tag_id IN dax_protocol_types.id_t, p_value IN VARCHAR2) IS
            l_pair dax_protocol_types.pair_t;
        BEGIN
            l_pair.tag.namespace_id := l_namespace_id;
            l_pair.tag.tag_id := p_tag_id;
            IF p_value IS NULL THEN
                l_pair.operator := dax_core_constants.OPERATOR_ACTION;
                l_pair.text_value := dax_core_constants.OPERATION_NULL;
            ELSE
                l_pair.text_value := p_value;
            END IF;
            l_block.pairs(TO_CHAR(l_namespace_id, 'TM9') || ':' || TO_CHAR(p_tag_id, 'TM9')) := l_pair;
        END put_text;
    BEGIN
        l_customer_id := require_customer_id(p_request, c_get_request, l_namespace_id);

        BEGIN
            SELECT customer_id, first_name, sur_name, email INTO l_customer
            FROM customer
            WHERE customer_id = l_customer_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                raise_application_error(-20121, 'Customer not found');
            WHEN TOO_MANY_ROWS THEN
                raise_application_error(-20121, 'Customer ID matches multiple rows');
        END;

        put_text(2002, l_customer.first_name);
        put_text(2003, l_customer.sur_name);
        put_text(2004, l_customer.email);
        l_reply := dax_message_factory.ok_message;
        l_reply.head.pairs('0:1').text_value := 'CRM:CUSTOMER.RESULT';
        l_reply.body.blocks(0) := l_block;
        l_reply.body.current_block_idx := 0;

        p_response.messages.EXTEND;
        p_response.messages(p_response.messages.LAST) := l_reply;
        p_response.preamble.msg_cnt := p_response.messages.COUNT;
    END get;

    PROCEDURE update_customer(
        p_request IN dax_protocol_types.message_t,
        p_response IN OUT NOCOPY dax_protocol_types.frame_t
    ) IS
        l_namespace_id CONSTANT dax_protocol_types.id_t := dax_semantic_registry.get_namespace_id('CRM');
        l_customer_id PLS_INTEGER;
        l_customer_rowid ROWID;
        l_first_name dax_protocol_types.text_t;
        l_surname dax_protocol_types.text_t;
        l_email dax_protocol_types.text_t;
        l_has_first_name PLS_INTEGER;
        l_has_surname PLS_INTEGER;
        l_has_email PLS_INTEGER;

        PROCEDURE read_field(
            p_tag_id IN dax_protocol_types.id_t,
            p_present OUT PLS_INTEGER,
            p_value OUT dax_protocol_types.text_t
        ) IS
            l_key CONSTANT dax_protocol_types.tag_key_t :=
                TO_CHAR(l_namespace_id, 'TM9') || ':' || TO_CHAR(p_tag_id, 'TM9');
            l_pair dax_protocol_types.pair_t;
        BEGIN
            p_present := 0;
            IF NOT p_request.body.blocks(0).pairs.EXISTS(l_key) THEN
                RETURN;
            END IF;

            l_pair := p_request.body.blocks(0).pairs(l_key);
            IF l_pair.value_kind = dax_protocol_types.c_value_text
                AND l_pair.operator = dax_core_constants.OPERATOR_EQUAL
                AND l_pair.text_value IS NOT NULL THEN
                p_value := l_pair.text_value;
            ELSIF l_pair.value_kind = dax_protocol_types.c_value_text
                AND l_pair.operator = dax_core_constants.OPERATOR_ACTION
                AND l_pair.text_value = dax_core_constants.OPERATION_NULL THEN
                p_value := NULL;
            ELSE
                raise_application_error(-20120, 'Expected a text assignment or ^N for tag ' || l_key);
            END IF;
            p_present := 1;
        END read_field;
    BEGIN
        l_customer_id := require_customer_id(p_request, c_update_request, l_namespace_id);
        read_field(2002, l_has_first_name, l_first_name);
        read_field(2003, l_has_surname, l_surname);
        read_field(2004, l_has_email, l_email);

        IF l_has_first_name + l_has_surname + l_has_email = 0 THEN
            raise_application_error(-20120, 'Supply at least one customer field to update');
        END IF;

        BEGIN
            SELECT ROWID INTO l_customer_rowid
            FROM customer
            WHERE customer_id = l_customer_id
            FOR UPDATE;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                raise_application_error(-20121, 'Customer not found');
            WHEN TOO_MANY_ROWS THEN
                raise_application_error(-20121, 'Customer ID matches multiple rows');
        END;

        UPDATE customer
        SET first_name = CASE WHEN l_has_first_name = 1 THEN l_first_name ELSE first_name END,
            sur_name = CASE WHEN l_has_surname = 1 THEN l_surname ELSE sur_name END,
            email = CASE WHEN l_has_email = 1 THEN l_email ELSE email END
        WHERE ROWID = l_customer_rowid;

        p_response.messages.EXTEND;
        p_response.messages(p_response.messages.LAST) := dax_message_factory.ok_message;
        p_response.preamble.msg_cnt := p_response.messages.COUNT;
    END update_customer;

    PROCEDURE handle_get(
        p_request IN dax_protocol_types.message_t,
        p_response OUT dax_protocol_types.message_t
    ) IS
        l_frame dax_protocol_types.frame_t;
    BEGIN
        get(p_request, l_frame);
        p_response := l_frame.messages(1);
    END handle_get;
END customer_handler;
/
SHOW ERRORS PACKAGE BODY customer_handler
