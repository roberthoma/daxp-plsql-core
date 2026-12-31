-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
CREATE OR REPLACE PACKAGE dax_data_type AS
    SUBTYPE code_t IS VARCHAR2(7 CHAR);

    DT_STRING          CONSTANT code_t := 'STR';
    DT_INTEGER         CONSTANT code_t := 'INT';
    DT_LONG            CONSTANT code_t := 'LNG';
    DT_DOUBLE          CONSTANT code_t := 'DBL';
    DT_DECIMAL         CONSTANT code_t := 'DEC';
    DT_BOOLEAN         CONSTANT code_t := 'BLN';
    DT_CHARACTER       CONSTANT code_t := 'CHR';
    DT_LOCAL_DATE      CONSTANT code_t := 'LDD';
    DT_LOCAL_DATE_TIME CONSTANT code_t := 'LDT';
    DT_DAY_OF_MONTH    CONSTANT code_t := 'DAY';
    DT_DURATION        CONSTANT code_t := 'DUR';
    DT_JSON            CONSTANT code_t := 'JSON';
    DT_XML             CONSTANT code_t := 'XML';
    DT_CSV             CONSTANT code_t := 'CSV';
    DT_REGEXP          CONSTANT code_t := 'REGX';
    DT_EMAIL           CONSTANT code_t := 'EML';
    DT_ENTITY          CONSTANT code_t := 'ENT';
    DT_COLLECTION      CONSTANT code_t := 'COL';
    DT_TAG             CONSTANT code_t := 'TAG';
    DT_MESSAGE_TYPE    CONSTANT code_t := 'MSG';
    DT_QUANTITY        CONSTANT code_t := 'QNT';
    DT_REFERENCE       CONSTANT code_t := 'REF';
    DT_NONE            CONSTANT code_t := 'NONE';
    DT_UNKNOWN         CONSTANT code_t := 'UNKNOWN';

    -- Looks up a wire code case-insensitively. NULL means no match.
    FUNCTION from_code(p_code IN VARCHAR2) RETURN code_t;
    FUNCTION get_description(p_code IN VARCHAR2) RETURN VARCHAR2;
    FUNCTION is_primitive_type(p_code IN VARCHAR2) RETURN BOOLEAN;
END dax_data_type;
/
SHOW ERRORS PACKAGE dax_data_type

CREATE OR REPLACE PACKAGE BODY dax_data_type AS
    TYPE type_info_t IS RECORD (
        description VARCHAR2(256 CHAR),
        primitive BOOLEAN
    );
    TYPE type_map_t IS TABLE OF type_info_t INDEX BY code_t;
    g_types type_map_t;

    PROCEDURE register_type(
        p_code IN code_t,
        p_description IN VARCHAR2,
        p_primitive IN BOOLEAN
    ) IS
        l_info type_info_t;
    BEGIN
        l_info.description := p_description;
        l_info.primitive := p_primitive;
        g_types(p_code) := l_info;
    END register_type;

    FUNCTION from_code(p_code IN VARCHAR2) RETURN code_t IS
        l_code VARCHAR2(32767) := UPPER(p_code);
    BEGIN
        IF l_code IS NOT NULL AND LENGTH(l_code) <= 7 AND g_types.EXISTS(l_code) THEN
            RETURN l_code;
        END IF;
        RETURN NULL;
    END from_code;

    FUNCTION get_description(p_code IN VARCHAR2) RETURN VARCHAR2 IS
        l_code code_t := from_code(p_code);
    BEGIN
        IF l_code IS NULL THEN
            RETURN NULL;
        END IF;
        RETURN g_types(l_code).description;
    END get_description;

    FUNCTION is_primitive_type(p_code IN VARCHAR2) RETURN BOOLEAN IS
        l_code code_t := from_code(p_code);
    BEGIN
        IF l_code IS NULL THEN
            RETURN FALSE;
        END IF;
        RETURN g_types(l_code).primitive;
    END is_primitive_type;
BEGIN
    register_type(DT_STRING, 'Standard text ', TRUE);
    register_type(DT_INTEGER, '32-bit signed integer (Oracle NUMBER(9,0))', TRUE);
    register_type(DT_LONG, '64-bit signed integer (Oracle NUMBER(18,0))', TRUE);
    register_type(DT_DOUBLE, 'Binary floating point (Oracle BINARY_DOUBLE)', TRUE);
    register_type(DT_DECIMAL, 'Precise fixed-point decimal (Oracle NUMBER)', TRUE);
    register_type(DT_BOOLEAN, 'Boolean value (Oracle CHAR(1) Y/N)', TRUE);
    register_type(DT_CHARACTER, 'Boolean value (Oracle CHAR(1) )', TRUE);
    register_type(DT_LOCAL_DATE, 'Date without time (YYYY-MM-DD)', TRUE);
    register_type(DT_LOCAL_DATE_TIME, 'Date and time (TIMESTAMP)', TRUE);
    register_type(DT_DAY_OF_MONTH, 'Day of month value (1-31)', TRUE);
    register_type(DT_DURATION, 'Time interval/duration', TRUE);
    register_type(DT_JSON, 'JavaScript Object Notation structured string', TRUE);
    register_type(DT_XML, 'eXtensible Markup Language structured string', TRUE);
    register_type(DT_CSV, 'Comma Separated Values stream', TRUE);
    register_type(DT_REGEXP, 'Regular expression pattern', FALSE);
    register_type(DT_EMAIL, 'Email address validation format', FALSE);
    register_type(DT_ENTITY, 'DAXP Entity / Object structure', FALSE);
    register_type(DT_COLLECTION, 'Universal DAXP Collection (C) with attributes', FALSE);
    register_type(DT_TAG, 'Reference to another tag/field within the frame', TRUE);
    register_type(DT_MESSAGE_TYPE, 'Message type', TRUE);
    register_type(DT_QUANTITY, 'Quantity', TRUE);
    register_type(DT_REFERENCE, 'The reference type by tag', FALSE);
    register_type(DT_NONE, 'None, not try detected', FALSE);
    register_type(DT_UNKNOWN, 'Unknown', FALSE);
END dax_data_type;
/
SHOW ERRORS PACKAGE BODY dax_data_type
