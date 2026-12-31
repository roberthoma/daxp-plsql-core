-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
CREATE OR REPLACE PACKAGE dax_logger AS
    SUBTYPE level_t IS PLS_INTEGER;

    c_trace CONSTANT level_t := 10;
    c_debug CONSTANT level_t := 20;
    c_info  CONSTANT level_t := 30;
    c_warn  CONSTANT level_t := 40;
    c_error CONSTANT level_t := 50;
    c_off   CONSTANT level_t := 60;

    -- The minimum level is session-local and defaults to INFO.
    PROCEDURE set_level(p_level IN level_t);
    FUNCTION get_level RETURN level_t;
    FUNCTION is_enabled(p_level IN level_t) RETURN BOOLEAN;

    -- Install LOGS_tab.sql before compiling the package body.
    -- Each enabled message inserts one row in the caller's transaction.
    -- Enable DBMS_OUTPUT in the client to read the log lines.
    -- Long messages are split across lines, each with the same prefix.
    PROCEDURE log(
        p_level   IN level_t,
        p_message IN VARCHAR2,
        p_source  IN VARCHAR2 DEFAULT NULL
    );

    PROCEDURE trace(p_message IN VARCHAR2, p_source IN VARCHAR2 DEFAULT NULL);
    PROCEDURE debug(p_message IN VARCHAR2, p_source IN VARCHAR2 DEFAULT NULL);
    PROCEDURE info(p_message IN VARCHAR2, p_source IN VARCHAR2 DEFAULT NULL);
    PROCEDURE warn(p_message IN VARCHAR2, p_source IN VARCHAR2 DEFAULT NULL);
    PROCEDURE error(p_message IN VARCHAR2, p_source IN VARCHAR2 DEFAULT NULL);
    PROCEDURE off;
END dax_logger;
/
SHOW ERRORS PACKAGE dax_logger
