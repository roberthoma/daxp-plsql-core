-- Run after installing the message factory, frame parser, preamble codec and message codec.
SET SERVEROUTPUT ON
DECLARE
    l_mapper dax_reference_mapper.mapper_t;
    l_preamble dax_protocol_types.preamble_t;
    l_message dax_protocol_types.message_t;
    l_pair dax_protocol_types.pair_t;
    l_block dax_protocol_types.block_t;
    l_frame dax_protocol_types.frame_t;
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
    l_preamble.namespace_id := 101;
    l_preamble.pair_separator := dax_core_constants.DEFAULT_PAIR_SEPARATOR;
    l_message := dax_message_factory.ok_message;

    l_wire := dax_message_codec.encode(l_message, l_preamble, l_mapper);
    verify(DBMS_LOB.SUBSTR(l_wire, 200) = '$:1=$:OK' || l_preamble.pair_separator
        || '$:9=135' || l_preamble.pair_separator, 'OK wire format and computed checksum');
    l_frame := dax_frame_parser.parseFrame(
        dax_preamble_codec.encode(l_preamble, l_mapper) || l_wire, l_mapper);
    verify(l_frame.messages.COUNT = 1, 'one decoded message');
    verify(l_frame.messages(1).head.pairs('0:1').text_value = '$:OK', 'decoded OK message type');

    l_preamble.pair_separator := '|';
    l_pair.tag.namespace_id := l_preamble.namespace_id;
    l_pair.tag.tag_id := 2080;
    l_pair.text_value := 'x|y' || CHR(92);
    l_block.pairs('101:2080') := l_pair;
    l_message.body.blocks(0) := l_block;
    l_wire := dax_message_codec.encode(l_message, l_preamble, l_mapper);
    l_frame := dax_frame_parser.parseFrame(
        dax_preamble_codec.encode(l_preamble, l_mapper) || l_wire, l_mapper);
    verify(l_frame.messages(1).body.blocks(0).pairs('101:2080').text_value
        = l_pair.text_value, 'escaped body value round trip');

    l_message.body.blocks(1) := l_block;
    BEGIN
        l_wire := dax_message_codec.encode(l_message, l_preamble, l_mapper);
        raise_application_error(-20999, 'Multiple body blocks were accepted');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE <> -20113 OR INSTR(SQLERRM, 'Only an unindexed body block') = 0 THEN
                RAISE;
            END IF;
    END;

    DBMS_OUTPUT.PUT_LINE('DaxMessageCodec tests passed');
END;
/
