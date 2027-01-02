-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Install after dax_core_messages and dax_message_factory.
CREATE OR REPLACE PACKAGE dax_handler_registry AS
    -- The schema owner can add a new route for the current Oracle session.
    -- A handler takes message_t IN, then message_t OUT or frame_t IN OUT.
    PROCEDURE register_handler(
        p_message_type IN VARCHAR2,
        p_package_name IN VARCHAR2,
        p_procedure_name IN VARCHAR2
    );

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

    TYPE handler_t IS RECORD (
        procedure_name VARCHAR2(512),
        takes_frame BOOLEAN
    );
    TYPE handler_map_t IS TABLE OF handler_t INDEX BY VARCHAR2(32767);
    g_handlers handler_map_t;

    PROCEDURE register_handler(
        p_message_type IN VARCHAR2,
        p_package_name IN VARCHAR2,
        p_procedure_name IN VARCHAR2
    ) IS
        l_owner CONSTANT VARCHAR2(128) := SYS_CONTEXT('USERENV', 'CURRENT_USER');
        l_package_name CONSTANT VARCHAR2(32767) := UPPER(p_package_name);
        l_procedure_name CONSTANT VARCHAR2(32767) := UPPER(p_procedure_name);
        l_matches PLS_INTEGER;
        l_response_type VARCHAR2(128);
        l_handler handler_t;
    BEGIN
        IF SYS_CONTEXT('USERENV', 'SESSION_USER') <> l_owner THEN
            raise_application_error(-20119, 'Only the registry schema owner can register handlers');
        END IF;
        IF TRIM(p_message_type) IS NULL OR NVL(LENGTHB(p_message_type), 0) > 32767 THEN
            raise_application_error(-20119, 'A message type is required');
        END IF;
        IF g_handlers.EXISTS(p_message_type) THEN
            raise_application_error(-20119, 'A handler is already registered for this message type');
        END IF;
        IF p_package_name IS NULL OR p_procedure_name IS NULL
            OR NOT REGEXP_LIKE(p_package_name, '^[A-Za-z][A-Za-z0-9_$#]{0,127}$', 'c')
            OR NOT REGEXP_LIKE(p_procedure_name, '^[A-Za-z][A-Za-z0-9_$#]{0,127}$', 'c') THEN
            raise_application_error(-20119, 'Use unquoted package and procedure names');
        END IF;

        SELECT COUNT(*), MAX(response_type) INTO l_matches, l_response_type
        FROM (
            SELECT MAX(CASE WHEN position = 2 THEN type_subname END) AS response_type
            FROM user_arguments
            WHERE package_name = l_package_name
              AND object_name = l_procedure_name
              AND data_level = 0
            GROUP BY subprogram_id
            HAVING COUNT(*) = 2 AND SUM(CASE
                WHEN type_owner = l_owner AND type_name = 'DAX_PROTOCOL_TYPES'
                     AND ((position = 1 AND type_subname = 'MESSAGE_T' AND in_out = 'IN')
                       OR (position = 2 AND type_subname = 'MESSAGE_T' AND in_out = 'OUT')
                       OR (position = 2 AND type_subname = 'FRAME_T' AND in_out = 'IN/OUT'))
                THEN 1 ELSE 0 END) = 2
        );
        IF l_matches <> 1 THEN
            raise_application_error(-20119, 'Handler must take message_t IN, then message_t OUT or frame_t IN OUT');
        END IF;

        l_handler.procedure_name := DBMS_ASSERT.ENQUOTE_NAME(l_owner, FALSE) || '.'
            || DBMS_ASSERT.ENQUOTE_NAME(l_package_name) || '.'
            || DBMS_ASSERT.ENQUOTE_NAME(l_procedure_name);
        l_handler.takes_frame := l_response_type = 'FRAME_T';
        g_handlers(p_message_type) := l_handler;
    END register_handler;

    PROCEDURE dispatch_into(
        p_message IN dax_protocol_types.message_t,
        p_frame IN OUT NOCOPY dax_protocol_types.frame_t
    ) IS
        l_type dax_protocol_types.pair_t;
        l_response dax_protocol_types.message_t;
        l_handler handler_t;
        l_call VARCHAR2(600);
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

        l_handler := g_handlers(l_type.text_value);
        l_call := 'BEGIN ' || l_handler.procedure_name || '(:request, :response); END;';
        IF l_handler.takes_frame THEN
            EXECUTE IMMEDIATE l_call USING IN p_message, IN OUT p_frame;
        ELSE
            EXECUTE IMMEDIATE l_call USING IN p_message, OUT l_response;
            p_frame.messages.EXTEND;
            p_frame.messages(p_frame.messages.LAST) := l_response;
        END IF;
        p_frame.preamble.msg_cnt := p_frame.messages.COUNT;
    END dispatch_into;

    FUNCTION dispatch(p_message IN dax_protocol_types.message_t)
        RETURN dax_protocol_types.message_t IS
        l_frame dax_protocol_types.frame_t;
    BEGIN
        dispatch_into(p_message, l_frame);
        IF l_frame.messages.COUNT <> 1 THEN
            raise_application_error(-20114, 'Single-message dispatch requires exactly one response');
        END IF;
        RETURN l_frame.messages(l_frame.messages.FIRST);
    END dispatch;

    PROCEDURE execute(
        p_request IN dax_protocol_types.frame_t,
        p_response IN OUT dax_protocol_types.frame_t
    ) IS
        l_frame dax_protocol_types.frame_t := p_response;
        l_index PLS_INTEGER := p_request.messages.FIRST;
    BEGIN
        WHILE l_index IS NOT NULL LOOP
            dispatch_into(p_request.messages(l_index), l_frame);
            l_index := p_request.messages.NEXT(l_index);
        END LOOP;
        l_frame.preamble.msg_cnt := l_frame.messages.COUNT;
        p_response := l_frame;
    END execute;
BEGIN
    g_handlers(dax_core_messages.PING_REQ).procedure_name := 'dax_message_factory.ping';
    g_handlers(dax_core_messages.PING_REQ).takes_frame := FALSE;
    g_handlers(dax_core_messages.ABOUT_REQ).procedure_name := 'dax_message_factory.about';
    g_handlers(dax_core_messages.ABOUT_REQ).takes_frame := FALSE;
END dax_handler_registry;
/
SHOW ERRORS PACKAGE BODY dax_handler_registry
