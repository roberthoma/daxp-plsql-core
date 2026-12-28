-- Run in the same Oracle session that registered the semantic tags.
-- For example, run @cmr_tag_maps.sql first from the tests directory.
SET SERVEROUTPUT ON SIZE UNLIMITED
DECLARE
    l_registry dax_semantic_registry.tag_registry_t := dax_semantic_registry.get_tag_registry;
    l_tag_key dax_registry_types.tag_key_t;
    l_attribute_key dax_registry_types.tag_key_t;
    l_attributes dax_registry_types.attribute_map_t;
    l_pair dax_protocol_types.pair_t;
    l_index PLS_INTEGER;

    FUNCTION tag_text(p_tag dax_protocol_types.tag_t) RETURN VARCHAR2 IS
    BEGIN
        IF p_tag.namespace_id IS NULL OR p_tag.tag_id IS NULL THEN
            RETURN '<NULL>';
        END IF;
        RETURN TO_CHAR(p_tag.namespace_id, 'TM9') || ':' || TO_CHAR(p_tag.tag_id, 'TM9');
    END tag_text;

    PROCEDURE print_value(p_value VARCHAR2) IS
        l_offset PLS_INTEGER := 1;
    BEGIN
        IF p_value IS NULL THEN
            DBMS_OUTPUT.PUT_LINE('      <NULL>');
        ELSE
            WHILE l_offset <= LENGTH(p_value) LOOP
                DBMS_OUTPUT.PUT_LINE('      ' || SUBSTR(p_value, l_offset, 4000));
                l_offset := l_offset + 4000;
            END LOOP;
        END IF;
    END print_value;
BEGIN
    l_tag_key := l_registry.FIRST;
    IF l_tag_key IS NULL THEN
        DBMS_OUTPUT.PUT_LINE('The semantic tag registry is empty in this session.');
    END IF;

    WHILE l_tag_key IS NOT NULL LOOP
        DBMS_OUTPUT.PUT_LINE('Tag ' || l_tag_key);
        l_attributes := l_registry(l_tag_key).attributes;
        l_attribute_key := l_attributes.FIRST;
        WHILE l_attribute_key IS NOT NULL LOOP
            l_pair := l_attributes(l_attribute_key);
            DBMS_OUTPUT.PUT_LINE('  ' || l_attribute_key || ' ' || l_pair.operator
                || ' [' || l_pair.value_kind || ']');
            CASE l_pair.value_kind
                WHEN dax_protocol_types.c_value_text THEN print_value(l_pair.text_value);
                WHEN dax_protocol_types.c_value_integer THEN print_value(TO_CHAR(l_pair.integer_value, 'TM9'));
                WHEN dax_protocol_types.c_value_number THEN print_value(TO_CHAR(l_pair.number_value, 'TM9'));
                WHEN dax_protocol_types.c_value_boolean THEN
                    print_value(CASE WHEN l_pair.boolean_value THEN 'Y' WHEN NOT l_pair.boolean_value THEN 'N' END);
                WHEN dax_protocol_types.c_value_tag THEN print_value(tag_text(l_pair.tag_value));
                WHEN dax_protocol_types.c_value_datatype THEN print_value(l_pair.datatype_value);
                WHEN dax_protocol_types.c_value_tag_set THEN
                    l_index := l_pair.tag_set_value.FIRST;
                    IF l_index IS NULL THEN
                        print_value('<EMPTY>');
                    END IF;
                    WHILE l_index IS NOT NULL LOOP
                        print_value(tag_text(l_pair.tag_set_value(l_index)));
                        l_index := l_pair.tag_set_value.NEXT(l_index);
                    END LOOP;
                ELSE print_value('<UNKNOWN VALUE KIND>');
            END CASE;
            l_attribute_key := l_attributes.NEXT(l_attribute_key);
        END LOOP;
        l_tag_key := l_registry.NEXT(l_tag_key);
    END LOOP;
END;
/
