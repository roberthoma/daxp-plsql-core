-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
CREATE OR REPLACE PACKAGE BODY dax_logger AS
    g_level level_t := c_info;

    FUNCTION level_name(p_level IN level_t) RETURN VARCHAR2 IS
    BEGIN
        CASE p_level
            WHEN c_trace THEN RETURN 'TRACE';
            WHEN c_debug THEN RETURN 'DEBUG';
            WHEN c_info  THEN RETURN 'INFO';
            WHEN c_warn  THEN RETURN 'WARN';
            WHEN c_error THEN RETURN 'ERROR';
            WHEN c_off   THEN RETURN 'OFF';
            ELSE raise_application_error(-20109, 'Invalid DAX logger level');
        END CASE;
    END level_name;

    PROCEDURE set_level(p_level IN level_t) IS
    BEGIN
        IF p_level IS NULL OR p_level NOT IN (c_trace, c_debug, c_info, c_warn, c_error, c_off) THEN
            raise_application_error(-20109, 'Invalid DAX logger level');
        END IF;
        g_level := p_level;
    END set_level;

    FUNCTION get_level RETURN level_t IS
    BEGIN
        RETURN g_level;
    END get_level;

    FUNCTION is_enabled(p_level IN level_t) RETURN BOOLEAN IS
    BEGIN
        RETURN p_level IS NOT NULL
            AND p_level IN (c_trace, c_debug, c_info, c_warn, c_error)
            AND p_level >= g_level;
    END is_enabled;

    PROCEDURE log(
        p_level   IN level_t,
        p_message IN VARCHAR2,
        p_source  IN VARCHAR2 DEFAULT NULL
    ) IS
        c_chunk_chars CONSTANT PLS_INTEGER := 4000;
        l_level_name VARCHAR2(5) := level_name(p_level);
        l_logged_at TIMESTAMP(6) WITH TIME ZONE;
        l_source logs.source%TYPE;
        l_prefix VARCHAR2(32767);
        l_offset PLS_INTEGER := 1;
    BEGIN
        IF NOT is_enabled(p_level) THEN
            RETURN;
        END IF;

        l_logged_at := SYSTIMESTAMP;
        l_source := SUBSTR(p_source, 1, 200);
        INSERT INTO logs (logged_at, log_level, source, message)
        VALUES (l_logged_at, p_level, l_source, TO_CLOB(p_message));

        l_prefix := TO_CHAR(l_logged_at, 'YYYY-MM-DD"T"HH24:MI:SS.FF3TZH:TZM')
            || ' [' || l_level_name || '] ';
        IF l_source IS NOT NULL THEN
            l_prefix := l_prefix || l_source || ' - ';
        END IF;

        LOOP
            DBMS_OUTPUT.PUT_LINE(l_prefix || SUBSTR(p_message, l_offset, c_chunk_chars));
            l_offset := l_offset + c_chunk_chars;
            EXIT WHEN l_offset > NVL(LENGTH(p_message), 0);
        END LOOP;
    END log;

    PROCEDURE trace(p_message IN VARCHAR2, p_source IN VARCHAR2 DEFAULT NULL) IS
    BEGIN
        log(c_trace, p_message, p_source);
    END trace;

    PROCEDURE debug(p_message IN VARCHAR2, p_source IN VARCHAR2 DEFAULT NULL) IS
    BEGIN
        log(c_debug, p_message, p_source);
    END debug;

    PROCEDURE info(p_message IN VARCHAR2, p_source IN VARCHAR2 DEFAULT NULL) IS
    BEGIN
        log(c_info, p_message, p_source);
    END info;

    PROCEDURE warn(p_message IN VARCHAR2, p_source IN VARCHAR2 DEFAULT NULL) IS
    BEGIN
        log(c_warn, p_message, p_source);
    END warn;

    PROCEDURE error(p_message IN VARCHAR2, p_source IN VARCHAR2 DEFAULT NULL) IS
    BEGIN
        log(c_error, p_message, p_source);
    END error;

    PROCEDURE off IS
    BEGIN
        set_level(c_off);
    END off;
END dax_logger;
/
SHOW ERRORS PACKAGE BODY dax_logger
