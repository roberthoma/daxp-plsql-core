CREATE OR REPLACE PACKAGE dax_core_tags AS

    -- Types
    SUBTYPE tag_id_t IS NUMBER;

    -- =========================================================================
    -- UNKNOWN_TAG
    -- =========================================================================
    UNKNOWN_TAG                 CONSTANT tag_id_t := -1;

    -- =========================================================================
    -- Head TAGS
    -- =========================================================================
    MSG_TYPE                    CONSTANT tag_id_t := 1;
    MSG_ROLE                    CONSTANT tag_id_t := 2;
    MSG_BLOCK_QUANTITY          CONSTANT tag_id_t := 3;

    -- =========================================================================
    -- Body tags
    -- =========================================================================
    BLOCK_INDEX                 CONSTANT tag_id_t := 4;
    BLOCK_TYPE                  CONSTANT tag_id_t := 5;

    -- =========================================================================
    -- Trailer tag
    -- =========================================================================
    CHECKSUM                    CONSTANT tag_id_t := 9;

    -- =========================================================================
    -- Universal tag
    -- =========================================================================
    ENTRY_TAG                   CONSTANT tag_id_t := 6;
    ENTRY_OWNER_ID              CONSTANT tag_id_t := 7;
    ENTRY_NAME                  CONSTANT tag_id_t := 11;
    ENTRY_DESCRIPTION           CONSTANT tag_id_t := 12;
    ENTRY_SYMBOL                CONSTANT tag_id_t := 15;

    TAG_OWNER_ID                CONSTANT tag_id_t := 111;

    ENTRY_VALUE                 CONSTANT tag_id_t := 103;
    ENTRY_VALUE_DEFAULT         CONSTANT tag_id_t := 104;

    FIELD_VALUE_PREFIX          CONSTANT tag_id_t := 107;
    REQ_FIELD_LIST              CONSTANT tag_id_t := 108;

    TAG_LIST                    CONSTANT tag_id_t := 115;
    ENTITY_DATA_TYPE_ID         CONSTANT tag_id_t := 118;
    FIELD_ROLE                  CONSTANT tag_id_t := 122;

    ENTITY_NAME                 CONSTANT tag_id_t := 143;

    -- Use in multi message transaction, tag is head item
    MSG_TRANSACTION_ID          CONSTANT tag_id_t := 150;

    -- =========================================================================
    -- Attributes / Message Attributes
    -- =========================================================================
    MESSAGE_TAGS                CONSTANT tag_id_t := 151;
    MESSAGE_RELATED_MSGS        CONSTANT tag_id_t := 152;

    ATR_DATA_TYPE               CONSTANT tag_id_t := 20;
    ATR_REF_TAG_ID              CONSTANT tag_id_t := 21;
    ATR_REF_TYPE                CONSTANT tag_id_t := 22;

    ATR_RANGE_MIN_VALUE         CONSTANT tag_id_t := 161;
    ATR_RANGE_MAX_VALUE         CONSTANT tag_id_t := 162;
    ATR_PRECISION               CONSTANT tag_id_t := 163;
    ATR_STEP_SIZE               CONSTANT tag_id_t := 164;
    ATR_UNIT_ID                 CONSTANT tag_id_t := 165;
    ATR_NULLABLE                CONSTANT tag_id_t := 166;
    ATR_SIZE_MAX                CONSTANT tag_id_t := 167;
    ATR_SIZE_MIN                CONSTANT tag_id_t := 168;
    ATR_READONLY                CONSTANT tag_id_t := 169;

    ATR_IS_DEPRECATED           CONSTANT tag_id_t := 170;
    VALUE_IS_EDITABLE           CONSTANT tag_id_t := 172;

    -- =========================================================================
    -- Collections
    -- =========================================================================
    COLLECTION_ID               CONSTANT tag_id_t := 200;
    COLLECTION_KEY              CONSTANT tag_id_t := 201;
    COLLECTION_VALUE            CONSTANT tag_id_t := 202;

    COLLECTION_ALLOW_DUPLICATES CONSTANT tag_id_t := 210;
    COLLECTION_HAS_KEY          CONSTANT tag_id_t := 211;
    COLLECTION_IS_ORDERED       CONSTANT tag_id_t := 212;
    COLLECTION_IS_NAVIGABLE     CONSTANT tag_id_t := 213;
    COLLECTION_IS_DICTIONARY    CONSTANT tag_id_t := 214;
    COLLECTION_IS_CLOSED        CONSTANT tag_id_t := 215;

    COLLECTION_KEY_DATA_TYPE    CONSTANT tag_id_t := 225;
    COLLECTION_KEY_TYPE_REF_ID  CONSTANT tag_id_t := 226;

    COLLECTION_VALUE_DATA_TYPE  CONSTANT tag_id_t := 227;
    COLLECTION_VALUE_TYPE_REF_ID CONSTANT tag_id_t := 228;

    COLLECTION_BULK_DATA        CONSTANT tag_id_t := 230;
    IS_COLLECTION_INSTANCE      CONSTANT tag_id_t := 240;

    -- =========================================================================
    -- Errors & Logs
    -- =========================================================================
    ERR_FIELD_NR                CONSTANT tag_id_t := 324;
    ERR_FIELD_ID                CONSTANT tag_id_t := 325;
    ERR_DESCRIPTION             CONSTANT tag_id_t := 326;

    LOG_LEVEL                   CONSTANT tag_id_t := 250;

    -- =========================================================================
    -- Public Procedures / Functions
    -- =========================================================================
    PROCEDURE init;
    
    FUNCTION get_data_type(p_tag_id IN tag_id_t) RETURN VARCHAR2;

END dax_core_tags;
/