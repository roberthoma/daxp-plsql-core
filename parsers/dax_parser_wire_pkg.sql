-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
-- Shared wire parsing helpers. Install after dax_protocol_types.
CREATE OR REPLACE PACKAGE dax_parser_wire AS
    PROCEDURE fail(p_message VARCHAR2);
    FUNCTION trim_wire(p_text VARCHAR2) RETURN VARCHAR2;
    FUNCTION wire_slice(p_wire CLOB, p_start INTEGER, p_end INTEGER)
        RETURN dax_protocol_types.text_t;
    FUNCTION parse_integer(p_text VARCHAR2, p_field VARCHAR2) RETURN PLS_INTEGER;
    FUNCTION ascii_sum(p_text VARCHAR2) RETURN PLS_INTEGER;
END dax_parser_wire;
/
SHOW ERRORS PACKAGE dax_parser_wire

CREATE OR REPLACE PACKAGE BODY dax_parser_wire AS
    PROCEDURE fail(p_message VARCHAR2) IS
    BEGIN
        raise_application_error(-20108, p_message);
    END;

    FUNCTION trim_wire(p_text VARCHAR2) RETURN VARCHAR2 IS
        l_first PLS_INTEGER := 1;
        l_last PLS_INTEGER := NVL(LENGTH(p_text), 0);
    BEGIN
        WHILE l_first <= l_last AND ASCII(SUBSTR(p_text, l_first, 1)) <= 32 LOOP
            l_first := l_first + 1;
        END LOOP;
        WHILE l_last >= l_first AND ASCII(SUBSTR(p_text, l_last, 1)) <= 32 LOOP
            l_last := l_last - 1;
        END LOOP;
        RETURN SUBSTR(p_text, l_first, l_last - l_first + 1);
    END;

    FUNCTION wire_slice(p_wire CLOB, p_start INTEGER, p_end INTEGER)
        RETURN dax_protocol_types.text_t IS
        l_width INTEGER := p_end - p_start;
        l_text dax_protocol_types.text_t;
    BEGIN
        IF l_width = 0 THEN
            RETURN NULL;
        END IF;
        IF l_width > 32767 THEN
            fail('DAXP token exceeds the shared text limit');
        END IF;
        l_text := DBMS_LOB.SUBSTR(p_wire, l_width, p_start);
        -- CLOB offsets use UCS-2 units. SUBSTR may return less than requested.
        IF NVL(LENGTH2(l_text), 0) <> l_width THEN
            fail('DAXP token exceeds the shared text limit');
        END IF;
        RETURN l_text;
    END;

    FUNCTION parse_integer(p_text VARCHAR2, p_field VARCHAR2)
        RETURN PLS_INTEGER IS
        l_digits VARCHAR2(32767);
        l_value NUMBER;
    BEGIN
        IF p_text IS NULL OR NOT REGEXP_LIKE(p_text, '^[+-]?[0-9]+$', 'c') THEN
            fail('Invalid integer for ' || p_field);
        END IF;
        l_digits := LTRIM(p_text, '+-');
        l_digits := LTRIM(l_digits, '0');
        IF LENGTH(l_digits) > 10 THEN
            fail('Integer out of range for ' || p_field);
        END IF;
        l_value := NVL(TO_NUMBER(l_digits), 0);
        IF SUBSTR(p_text, 1, 1) = '-' THEN
            l_value := -l_value;
        END IF;
        IF l_value < -2147483648 OR l_value > 2147483647 THEN
            fail('Integer out of range for ' || p_field);
        END IF;
        RETURN l_value;
    END;

    FUNCTION ascii_sum(p_text VARCHAR2) RETURN PLS_INTEGER IS
        l_sum PLS_INTEGER := 0;
        l_code NUMBER;
    BEGIN
        -- Java's US-ASCII encoder replaces each unmappable character with '?'.
        FOR i IN 1 .. NVL(LENGTHC(p_text), 0) LOOP
            l_code := ASCII(SUBSTRC(p_text, i, 1));
            l_sum := l_sum + CASE WHEN l_code < 128 THEN l_code ELSE 63 END;
        END LOOP;
        RETURN l_sum;
    END ascii_sum;

END dax_parser_wire;
/
SHOW ERRORS PACKAGE BODY dax_parser_wire
