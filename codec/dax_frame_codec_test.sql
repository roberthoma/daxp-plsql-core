-- Run after installing the frame codec, frame parser and message factory.
SET SERVEROUTPUT ON
DECLARE
    l_mapper dax_reference_mapper.mapper_t;
    l_frame dax_protocol_types.frame_t;
    l_decoded dax_protocol_types.frame_t;
    l_wire CLOB;

    PROCEDURE verify(p_ok BOOLEAN, p_label VARCHAR2) IS
    BEGIN
        IF p_ok IS NULL OR NOT p_ok THEN
            raise_application_error(-20999, 'Assertion failed: ' || p_label);
        END IF;
    END verify;
BEGIN
    dax_reference_mapper.initialize(l_mapper);
    dax_reference_mapper.registerPredefined(l_mapper, '$', 0);
    dax_reference_mapper.registerPredefined(l_mapper, 'CRM', 101);

    l_frame.preamble.protocol_version := 'V1';
    l_frame.preamble.encoding := 'UTF-8';
    l_frame.preamble.namespace_id := 101;
    l_frame.preamble.pair_separator := '|';
    l_frame.preamble.msg_cnt := 42;

    FOR i IN 0 .. 2 LOOP
        IF i > 0 THEN
            l_frame.messages.EXTEND;
            l_frame.messages(i) := dax_message_factory.ok_message;
        END IF;
        IF i = 2 THEN
            l_frame.messages(i).head.pairs('0:1').text_value := 'SECOND';
        END IF;

        l_wire := dax_frame_codec.encode(l_frame, l_mapper);
        verify(DBMS_LOB.INSTR(l_wire, '|PS=0x7C}') > 0, 'custom separator declaration');
        IF i = 2 THEN
            verify(DBMS_LOB.INSTR(l_wire, '|MQ=2|') > 0, 'derived message count on the wire');
        ELSE
            verify(DBMS_LOB.INSTR(l_wire, '|MQ=') = 0, 'omitted message count for zero or one message');
        END IF;

        l_decoded := dax_frame_parser.parseFrame(l_wire, l_mapper);
        verify(l_decoded.messages.COUNT = i AND l_decoded.preamble.msg_cnt = i,
            'decoded message count for ' || i || ' messages');
        verify(l_decoded.preamble.namespace_id = 101 AND l_decoded.preamble.pair_separator = '|',
            'decoded namespace and separator');
        verify(l_frame.preamble.msg_cnt = 42, 'input preamble count preserved');

        IF i > 0 THEN
            verify(l_decoded.messages(1).head.pairs('0:1').text_value = '$:OK', 'first message');
        END IF;
        IF i = 2 THEN
            verify(l_decoded.messages(2).head.pairs('0:1').text_value = 'SECOND', 'second message');
        END IF;
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('DaxFrameCodec tests passed');
END;
/
