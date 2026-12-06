SET SERVEROUTPUT ON
DECLARE
    l_namespaces dax_reference_mapper.mapper_t;
    l_tag dax_protocol_types.tag_t;
    l_tags dax_protocol_types.tag_list_t;
    l_legacy_tag dax_tag_parser.tag_t;
    l_legacy_tags dax_tag_parser.tag_list_t;
    l_pair dax_protocol_types.pair_t;
    l_block dax_protocol_types.block_t;
    l_message dax_protocol_types.message_t;
    l_frame dax_protocol_types.frame_t;
    PROCEDURE check_result(p_ok BOOLEAN, p_message VARCHAR2) IS
    BEGIN
        IF p_ok IS NULL OR NOT p_ok THEN
            raise_application_error(-20999, p_message);
        END IF;
    END;
BEGIN
    dax_reference_mapper.initialize(l_namespaces, 101);
    dax_reference_mapper.registerPredefined(l_namespaces, '$', 0);
    l_tag := dax_tag_parser.parseDaxTag('$:1', 101, l_namespaces);
    l_legacy_tag := l_tag;
    l_tag := l_legacy_tag;
    check_result(l_tag.namespace_id = 0 AND l_tag.tag_id = 1, 'Shared tag assignment');
    l_tags := dax_tag_parser.parseDaxTagList('$:1;CRM:2', 101, l_namespaces);
    l_legacy_tags := l_tags;
    l_tags := l_legacy_tags;
    check_result(l_tags.COUNT = 2, 'Shared collection assignment');

    l_pair.tag := l_tag;
    l_pair.text_value := 'example';
    l_block.pairs('0:1') := l_pair;
    l_block.references_by_tag('0:1') := dax_protocol_types.id_list_t(1, 2);
    l_message.body.blocks(0) := l_block;
    l_message.body.current_block_idx := 0;
    l_frame.messages.EXTEND;
    l_frame.messages(1) := l_message;
    check_result(l_frame.messages(1).body.blocks(0).pairs('0:1').text_value = 'example',
                 'Nested frame storage');
    check_result(l_frame.messages(1).body.blocks(0).references_by_tag('0:1').COUNT = 2,
                 'Block reference storage');
    DBMS_OUTPUT.PUT_LINE('Protocol types integration smoke test passed');
END;
/
