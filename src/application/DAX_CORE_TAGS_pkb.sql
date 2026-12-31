CREATE OR REPLACE PACKAGE BODY dax_core_tags AS

    -- Associative arrays acting as equivalent to Java HashMaps
    TYPE t_cache IS TABLE OF VARCHAR2(100) INDEX BY PLS_INTEGER;
    g_sys_tag_cache     t_cache;
    g_sys_tag_datatype  t_cache;

    ----------------------------------------------------------------------------
    -- Private helper simulating daxpSysTag validation
    ----------------------------------------------------------------------------
    PROCEDURE register_sys_tag(
        p_tag_id    IN tag_id_t,
        p_data_type IN VARCHAR2 DEFAULT 'NONE'
    ) IS
    BEGIN
        IF g_sys_tag_cache.EXISTS(p_tag_id) THEN
            raise_application_error(-20001, 'Duplicate DAXP TAG ID detected: ' || p_tag_id);
        END IF;
        
        g_sys_tag_cache(p_tag_id) := 'TAG_' || p_tag_id;
        g_sys_tag_datatype(p_tag_id) := p_data_type;
    END register_sys_tag;

    ----------------------------------------------------------------------------
    -- Public: get_data_type
    ----------------------------------------------------------------------------
    FUNCTION get_data_type(p_tag_id IN tag_id_t) RETURN VARCHAR2 IS
    BEGIN
        IF g_sys_tag_datatype.EXISTS(p_tag_id) THEN
            RETURN g_sys_tag_datatype(p_tag_id);
        END IF;
        RETURN 'NONE';
    END get_data_type;

    ----------------------------------------------------------------------------
    -- Public: init procedure (equivalent to Java init method)
    ----------------------------------------------------------------------------
    PROCEDURE init IS
    BEGIN
        -- Put custom dictionary hooks or seed data here if needed
        NULL;
    END init;

-- =============================================================================
-- Initialization block (Runs once when the package is first loaded into session)
-- =============================================================================
BEGIN
    -- Register all core tags to ensure no duplicate IDs exist at startup
    register_sys_tag(UNKNOWN_TAG);
    
    -- Head Tags
    register_sys_tag(MSG_TYPE, 'MESSAGE_TYPE');
    register_sys_tag(MSG_ROLE);
    register_sys_tag(MSG_BLOCK_QUANTITY, 'QUANTITY');

    -- Body tags
    register_sys_tag(BLOCK_INDEX, 'QUANTITY');
    register_sys_tag(BLOCK_TYPE);

    -- Trailer tag
    register_sys_tag(CHECKSUM);

    -- Universal tags
    register_sys_tag(ENTRY_TAG);
    register_sys_tag(ENTRY_OWNER_ID);
    register_sys_tag(ENTRY_NAME);
    register_sys_tag(ENTRY_DESCRIPTION);
    register_sys_tag(ENTRY_SYMBOL);
    register_sys_tag(TAG_OWNER_ID);
    register_sys_tag(ENTRY_VALUE);
    register_sys_tag(ENTRY_VALUE_DEFAULT);
    register_sys_tag(FIELD_VALUE_PREFIX);
    register_sys_tag(REQ_FIELD_LIST);
    register_sys_tag(TAG_LIST);
    register_sys_tag(ENTITY_DATA_TYPE_ID);
    register_sys_tag(FIELD_ROLE);
    register_sys_tag(ENTITY_NAME);
    register_sys_tag(MSG_TRANSACTION_ID);

    -- Attributes
    register_sys_tag(MESSAGE_TAGS);
    register_sys_tag(MESSAGE_RELATED_MSGS);
    register_sys_tag(ATR_DATA_TYPE);
    register_sys_tag(ATR_REF_TAG_ID);
    register_sys_tag(ATR_REF_TYPE);
    register_sys_tag(ATR_RANGE_MIN_VALUE);
    register_sys_tag(ATR_RANGE_MAX_VALUE);
    register_sys_tag(ATR_PRECISION);
    register_sys_tag(ATR_STEP_SIZE);
    register_sys_tag(ATR_UNIT_ID);
    register_sys_tag(ATR_NULLABLE);
    register_sys_tag(ATR_SIZE_MAX);
    register_sys_tag(ATR_SIZE_MIN);
    register_sys_tag(ATR_READONLY);
    register_sys_tag(ATR_IS_DEPRECATED);
    register_sys_tag(VALUE_IS_EDITABLE);

    -- Collections
    register_sys_tag(COLLECTION_ID);
    register_sys_tag(COLLECTION_KEY);
    register_sys_tag(COLLECTION_VALUE);
    register_sys_tag(COLLECTION_ALLOW_DUPLICATES);
    register_sys_tag(COLLECTION_HAS_KEY);
    register_sys_tag(COLLECTION_IS_ORDERED);
    register_sys_tag(COLLECTION_IS_NAVIGABLE);
    register_sys_tag(COLLECTION_IS_DICTIONARY);
    register_sys_tag(COLLECTION_IS_CLOSED);
    register_sys_tag(COLLECTION_KEY_DATA_TYPE);
    register_sys_tag(COLLECTION_KEY_TYPE_REF_ID);
    register_sys_tag(COLLECTION_VALUE_DATA_TYPE);
    register_sys_tag(COLLECTION_VALUE_TYPE_REF_ID);
    register_sys_tag(COLLECTION_BULK_DATA);
    register_sys_tag(IS_COLLECTION_INSTANCE);

    -- Errors & Logs
    register_sys_tag(ERR_FIELD_NR);
    register_sys_tag(ERR_FIELD_ID);
    register_sys_tag(ERR_DESCRIPTION);
    register_sys_tag(LOG_LEVEL);

END dax_core_tags;
/