CREATE OR REPLACE PACKAGE dax_core_constants AS
    PROTOCOL_VERSION CONSTANT VARCHAR2(34 CHAR) := '0.8beta';
    -- DAXP namespace
    DAXP_NAMESPACE_ID          CONSTANT PLS_INTEGER := 0;
    DAXP_NAMESPACE_SYMBOL      CONSTANT VARCHAR2(4 CHAR) := 'DAXP';
    DAXP_NAMESPACE_TAG_PREFIX  CONSTANT VARCHAR2(1 CHAR) := '$';
    DAXP_SYMBOL                CONSTANT VARCHAR2(4 CHAR) := 'DAXP';
    -- CHR(38) keeps SQL*Plus substitution out of the description.
    DAXP_NAMESPACE_DESCRIPTION CONSTANT VARCHAR2(34 CHAR) :=
        'Data ' || CHR(38) || ' Attribute eXchange Protocol';

    -- Operators
    OPERATOR_EQUAL           CONSTANT VARCHAR2(1 CHAR) := '=';
    OPERATOR_REFERENCE       CONSTANT VARCHAR2(1 CHAR) := '@';
    OPERATOR_ACTION          CONSTANT VARCHAR2(1 CHAR) := '^';
    -- Retain the original PL/SQL name for callers.
    OPERATOR_BLOCK_REFERENCE CONSTANT VARCHAR2(1 CHAR) := OPERATOR_REFERENCE;

    -- Separators. Non-final Java fields remain mutable package variables.
    DEFAULT_PAIR_SEPARATOR   VARCHAR2(1 CHAR) := CHR(1);
    PREAMBLE_OPENING_BRACE   VARCHAR2(1 CHAR) := '{';
    PREAMBLE_CLOSING_BRACE   VARCHAR2(1 CHAR) := '}';
    PREAMBLE_PAIR_SEPARATOR  VARCHAR2(1 CHAR) := '|';

    NAMESPACE_TAG_SEPARATOR CONSTANT VARCHAR2(1 CHAR) := ':';
    TAG_LIST_SEPARATOR      CONSTANT VARCHAR2(1 CHAR) := ';';
    DECIMAL_SEPARATOR       CONSTANT VARCHAR2(1 CHAR) := '.';
    ESCAPE_CHAR             CONSTANT VARCHAR2(1 CHAR) := CHR(92);

    -- Bulk collection separators
    SEPARATOR_FILE   VARCHAR2(1 CHAR) := CHR(28); -- 0x001C, FS
    SEPARATOR_GROUP  VARCHAR2(1 CHAR) := CHR(29); -- 0x001D, GS
    SEPARATOR_RECORD VARCHAR2(1 CHAR) := CHR(30); -- 0x001E, RS
    SEPARATOR_UNIT   VARCHAR2(1 CHAR) := CHR(31); -- 0x001F, US
    END_OF_MEDIUM    VARCHAR2(1 CHAR) := CHR(25); -- 0x0019, EM

    -- Debug bulk collection separators
    DEBUG_SEPARATOR_FILE   VARCHAR2(1 CHAR) := '{';
    DEBUG_SEPARATOR_GROUP  VARCHAR2(1 CHAR) := CHR(29);
    DEBUG_SEPARATOR_RECORD VARCHAR2(1 CHAR) := '#';
    DEBUG_SEPARATOR_UNIT   VARCHAR2(1 CHAR) := ';';
    DEBUG_END_OF_MEDIUM    VARCHAR2(1 CHAR) := CHR(25);

    -- DAXP mappers
    START_IDX_MSG_MAPPER       CONSTANT PLS_INTEGER := 101;
    START_IDX_NAMESPACE_MAPPER CONSTANT PLS_INTEGER := 101;
    START_IDX_SCHEMA_MAPPER    CONSTANT PLS_INTEGER := 101;

    -- Operations
    OPERATION_NULL CONSTANT VARCHAR2(1 CHAR) := 'N';

    -- Existing PL/SQL separator list.
    TYPE pair_separator_list IS TABLE OF VARCHAR2(1 CHAR);
    ALLOWED_PAIR_SEPARATORS pair_separator_list := pair_separator_list(DEFAULT_PAIR_SEPARATOR, '|');
END dax_core_constants;
/

SHOW ERRORS PACKAGE dax_core_constants

-- Mutable package state is per Oracle session; collection indexes start at 1.
-- No package body is needed because this package declares no subprograms.
