-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
CREATE OR REPLACE PACKAGE BODY dax_tag_parser AS
    -- Local protocol literals avoid depending on constants package initialization.
    c_namespace_separator CONSTANT VARCHAR2(1) := ':';
    c_list_separator CONSTANT VARCHAR2(1) := ';';

    FUNCTION is_space(p_char VARCHAR2) RETURN BOOLEAN IS
    BEGIN
        RETURN ASCII(p_char) <= 32;
    END;

    FUNCTION trim_java(p_text VARCHAR2) RETURN VARCHAR2 IS
        l_start PLS_INTEGER := 1;
        l_end PLS_INTEGER := NVL(LENGTH(p_text), 0);
    BEGIN
        WHILE l_start <= l_end AND is_space(SUBSTR(p_text, l_start, 1)) LOOP
            l_start := l_start + 1;
        END LOOP;
        WHILE l_end >= l_start AND is_space(SUBSTR(p_text, l_end, 1)) LOOP
            l_end := l_end - 1;
        END LOOP;
        RETURN SUBSTR(p_text, l_start, l_end - l_start + 1);
    END;

    FUNCTION parseIntFromSequence(p_seq VARCHAR2, p_start PLS_INTEGER,
                                  p_end PLS_INTEGER) RETURN PLS_INTEGER IS
        l_num NUMBER := 0;
        l_digit PLS_INTEGER;
        l_char VARCHAR2(1 CHAR);
        l_has_digits BOOLEAN := FALSE;
    BEGIN
        IF p_start IS NULL OR p_end IS NULL THEN
            raise_application_error(-20101, 'Sequence bounds cannot be null');
        END IF;
        IF p_start >= p_end THEN
            raise_application_error(-20102, 'Empty tag ID');
        END IF;
        IF p_seq IS NULL OR p_start < 0 OR p_end > LENGTH(p_seq) THEN
            raise_application_error(-20101, 'Invalid sequence bounds');
        END IF;
        FOR i IN p_start .. p_end - 1 LOOP
            l_char := SUBSTR(p_seq, i + 1, 1);
            l_digit := INSTR('0123456789', l_char) - 1;
            IF l_digit >= 0 THEN
                -- NUMBER intermediate avoids PL/SQL overflow, then wraps like int.
                l_num := MOD(l_num * 10 + l_digit, 4294967296);
                l_has_digits := TRUE;
            ELSIF NOT is_space(l_char) THEN
                raise_application_error(-20103, 'Invalid character: ' || l_char);
            END IF;
        END LOOP;
        IF NOT l_has_digits THEN
            raise_application_error(-20104, 'No digits found');
        END IF;
        IF l_num >= 2147483648 THEN
            l_num := l_num - 4294967296;
        END IF;
        RETURN l_num;
    END parseIntFromSequence;

    FUNCTION parseDaxTag(p_tag_str VARCHAR2, p_msg_namespace_id PLS_INTEGER,
                        p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t)
        RETURN tag_t IS
        l_text VARCHAR2(32767);
        l_symbol VARCHAR2(32767);
        l_pos PLS_INTEGER;
        l_id_start PLS_INTEGER := 0;
        l_tag tag_t;
    BEGIN
        IF p_tag_str IS NULL THEN
            raise_application_error(-20105, 'NOT correct DaxTag: Input is null');
        END IF;
        l_text := trim_java(p_tag_str);
        IF l_text IS NULL THEN
            raise_application_error(-20106, 'NOT correct DaxTag: Input is empty or only whitespace');
        END IF;
        l_pos := INSTR(l_text, c_namespace_separator);
        IF l_pos > 0 THEN
            l_symbol := trim_java(SUBSTR(l_text, 1, l_pos - 1));
            l_id_start := l_pos;
        END IF;
        WHILE l_id_start < LENGTH(l_text)
              AND is_space(SUBSTR(l_text, l_id_start + 1, 1)) LOOP
            l_id_start := l_id_start + 1;
        END LOOP;
        l_tag.tag_id := parseIntFromSequence(l_text, l_id_start, LENGTH(l_text));
        IF l_symbol IS NULL THEN
            l_tag.namespace_id := p_msg_namespace_id;
        ELSE
            l_tag.namespace_id := dax_reference_mapper.getReferenceId(p_namespace_mapper, l_symbol);
        END IF;
        IF l_tag.namespace_id IS NULL OR l_tag.namespace_id < 0 THEN
            raise_application_error(-20107, 'Namespace ID must be zero (core) or positive');
        END IF;
        RETURN l_tag;
    END parseDaxTag;

    FUNCTION parseDaxTagList(p_tag_list_str VARCHAR2, p_msg_namespace_id PLS_INTEGER,
                            p_namespace_mapper IN OUT NOCOPY dax_reference_mapper.mapper_t)
        RETURN tag_list_t IS
        l_result tag_list_t := dax_protocol_types.tag_list_t();
        l_start PLS_INTEGER := 1;
        l_pos PLS_INTEGER;
        l_token VARCHAR2(32767);
        l_tag tag_t;
    BEGIN
        IF p_tag_list_str IS NULL THEN
            RETURN l_result;
        END IF;
        LOOP
            l_pos := INSTR(p_tag_list_str, c_list_separator, l_start);
            IF l_pos = 0 THEN
                l_token := trim_java(SUBSTR(p_tag_list_str, l_start));
            ELSE
                l_token := trim_java(SUBSTR(p_tag_list_str, l_start, l_pos - l_start));
            END IF;
            IF l_token IS NOT NULL THEN
                l_tag := parseDaxTag(l_token, p_msg_namespace_id, p_namespace_mapper);
                l_result.EXTEND;
                l_result(l_result.LAST) := l_tag;
            END IF;
            EXIT WHEN l_pos = 0;
            l_start := l_pos + 1;
        END LOOP;
        RETURN l_result;
    END parseDaxTagList;
END dax_tag_parser;
/
SHOW ERRORS PACKAGE BODY dax_tag_parser
