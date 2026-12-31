-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Install after dax_core_messages and dax_message_factory.
CREATE OR REPLACE PACKAGE dax_handler_registry AS
    FUNCTION dispatch(p_message IN dax_protocol_types.message_t)
        RETURN dax_protocol_types.message_t;

    -- Appends one response per request message in request order.
    PROCEDURE execute(
        p_request IN dax_protocol_types.frame_t,
        p_response IN OUT dax_protocol_types.frame_t
    );
END dax_handler_registry;
/
SHOW ERRORS PACKAGE dax_handler_registry

CREATE OR REPLACE PACKAGE BODY dax_handler_registry AS
    c_message_type_key CONSTANT dax_protocol_types.tag_key_t :=
        TO_CHAR(dax_core_constants.DAXP_NAMESPACE_ID, 'TM9')
        || dax_core_constants.NAMESPACE_TAG_SEPARATOR || TO_CHAR(dax_core_tags.MSG_TYPE, 'TM9');

    SUBTYPE handler_procedure_t IS VARCHAR2(128);
    TYPE handler_map_t IS TABLE OF handler_procedure_t INDEX BY VARCHAR2(32767);
    g_handlers handler_map_t;

    FUNCTION dispatch(p_message IN dax_protocol_types.message_t)
        RETURN dax_protocol_types.message_t IS
        l_type dax_protocol_types.pair_t;
        l_response dax_protocol_types.message_t;
    BEGIN
        IF NOT p_message.head.pairs.EXISTS(c_message_type_key) THEN
            raise_application_error(-20114, 'Request is missing MSG_TYPE');
        END IF;

        l_type := p_message.head.pairs(c_message_type_key);
        IF l_type.value_kind IS NULL OR l_type.value_kind <> dax_protocol_types.c_value_text
            OR l_type.operator IS NULL OR l_type.operator <> dax_core_constants.OPERATOR_EQUAL
            OR TRIM(l_type.text_value) IS NULL THEN
            raise_application_error(-20114, 'Invalid request MSG_TYPE');
        END IF;

        IF NOT g_handlers.EXISTS(l_type.text_value) THEN
            raise_application_error(-20114,
                'No handler registered for message type: ' || SUBSTR(l_type.text_value, 1, 200));
        END IF;

        -- The procedure name comes only from the package's private map.
        EXECUTE IMMEDIATE 'BEGIN ' || g_handlers(l_type.text_value)
            || '(:request, :response); END;'
            USING IN p_message, OUT l_response;
        RETURN l_response;
    END dispatch;

    PROCEDURE execute(
        p_request IN dax_protocol_types.frame_t,
        p_response IN OUT dax_protocol_types.frame_t
    ) IS
        l_responses dax_protocol_types.message_list_t := p_response.messages;
        l_index PLS_INTEGER := p_request.messages.FIRST;
    BEGIN
        WHILE l_index IS NOT NULL LOOP
            l_responses.EXTEND;
            l_responses(l_responses.LAST) := dispatch(p_request.messages(l_index));
            l_index := p_request.messages.NEXT(l_index);
        END LOOP;
        p_response.messages := l_responses;
        p_response.preamble.msg_cnt := l_responses.COUNT;
    END execute;
BEGIN
    g_handlers(dax_core_messages.PING_REQ) := 'dax_message_factory.ping';
    g_handlers(dax_core_messages.ABOUT_REQ) := 'dax_message_factory.about';
END dax_handler_registry;
/
SHOW ERRORS PACKAGE BODY dax_handler_registry
