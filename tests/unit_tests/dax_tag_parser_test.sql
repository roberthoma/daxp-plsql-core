SET SERVEROUTPUT ON
DECLARE
    l_mapper dax_reference_mapper.mapper_t;
    l_tag dax_tag_parser.tag_t;
    l_tags dax_tag_parser.tag_list_t;
    l_id PLS_INTEGER;
    PROCEDURE check_result(p_ok BOOLEAN, p_message VARCHAR2) IS
    BEGIN
        IF p_ok IS NULL OR NOT p_ok THEN
            raise_application_error(-20999, p_message);
        END IF;
    END;
    PROCEDURE expect_error(p_text VARCHAR2, p_code PLS_INTEGER) IS
        l_value dax_tag_parser.tag_t;
    BEGIN
        l_value := dax_tag_parser.parseDaxTag(p_text, 4, l_mapper);
        raise_application_error(-20999, 'Expected parse error');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE != p_code THEN RAISE; END IF;
    END;
BEGIN
    dax_reference_mapper.initialize(l_mapper, 101);
    dax_reference_mapper.registerPredefined(l_mapper, '$', 0);
    
    l_tag := dax_tag_parser.parseDaxTag('$' || CHR(10) || ' : 9 ', 4, l_mapper);
    dax_logger.trace('l_tag.tag_id='||l_tag.tag_id);
    check_result(l_tag.namespace_id = 0 AND l_tag.tag_id = 9, 'Core tag');

    l_tag := dax_tag_parser.parseDaxTag(' : 1029 ', 4, l_mapper);
    check_result(l_tag.namespace_id = 4 AND l_tag.tag_id = 1029, 'Empty prefix');
    
    l_tag := dax_tag_parser.parseDaxTag('CRM : 100', 4, l_mapper);
    check_result(l_tag.namespace_id = 101 AND l_tag.tag_id = 100, 'New namespace');
    
    l_tag := dax_tag_parser.parseDaxTag('CRM:101', 4, l_mapper);
    check_result(l_tag.namespace_id = 101, 'Namespace reuse');
    
    l_tag := dax_tag_parser.parseDaxTag('1 2', 4, l_mapper);
    check_result(l_tag.tag_id = 12, 'Embedded whitespace behavior');
    
    -- l_id := dax_tag_parser.parseIntFromSequence('x123y', 1, 4);
    -- check_result(l_id = 123, 'Zero-based exclusive bounds');
    
    -- l_id := dax_tag_parser.parseIntFromSequence('2147483648', 0, 10);
    -- check_result(l_id = -2147483648, 'Int overflow');
    

    l_tags := dax_tag_parser.parseDaxTagList(' ; $:1;; CRM:2; 3; ' || CHR(9), 4, l_mapper);
    check_result(l_tags.COUNT = 3, 'Skip empty list tokens');
    
    check_result(l_tags(1).namespace_id = 0 AND l_tags(2).namespace_id = 101
                 AND l_tags(3).namespace_id = 4, 'List order and namespaces');
    l_tags := dax_tag_parser.parseDaxTagList(NULL, 4, l_mapper);
    check_result(l_tags.COUNT = 0, 'Null list');
    expect_error(NULL, -20105);
    expect_error(' ' || CHR(10), -20106);
    expect_error('CRM:', -20102);
    expect_error('CRM:1:2', -20103);
    expect_error('-1', -20103);
    DBMS_OUTPUT.PUT_LINE('DaxTagParser smoke test passed');
END;
/
