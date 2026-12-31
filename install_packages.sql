-- Run as the DAXP schema owner with SQL*Plus or SQLcl.
-- On a fresh schema, run @/home/robert/repo/daxp-plsql-core/logger/LOGS_tab.sql first.
WHENEVER SQLERROR EXIT SQL.SQLCODE
WHENEVER OSERROR EXIT FAILURE
SET DEFINE OFF

DECLARE
    l_exists PLS_INTEGER;
BEGIN
    SELECT COUNT(*) INTO l_exists FROM user_tables WHERE table_name = 'LOGS';
    IF l_exists = 0 THEN
        raise_application_error(-20999, 'Install logger/LOGS_tab.sql before installing the packages');
    END IF;
END;
/

@/home/robert/repo/daxp-plsql-core/model/dax_protocol_types_pks.sql
@/home/robert/repo/daxp-plsql-core/application/dax_core_constants_pks.sql
@/home/robert/repo/daxp-plsql-core/application/dax_core_messages_pks.sql
@/home/robert/repo/daxp-plsql-core/application/dax_core_tags_pks.sql
@/home/robert/repo/daxp-plsql-core/application/dax_core_tags_pkb.sql

@/home/robert/repo/daxp-plsql-core/mapper/dax_reference_mapper_pks.sql
@/home/robert/repo/daxp-plsql-core/mapper/dax_reference_mapper_pkb.sql
@/home/robert/repo/daxp-plsql-core/registries/dax_registry_types_pkg.sql

@/home/robert/repo/daxp-plsql-core/logger/dax_logger_pks.sql
@/home/robert/repo/daxp-plsql-core/logger/dax_logger_pkb.sql

@/home/robert/repo/daxp-plsql-core/parsers/dax_parser_wire_pkg.sql
@/home/robert/repo/daxp-plsql-core/parsers/dax_tag_parser_pks.sql
@/home/robert/repo/daxp-plsql-core/parsers/dax_tag_parser_pkb.sql
@/home/robert/repo/daxp-plsql-core/parsers/dax_preamble_parser_pkg.sql
@/home/robert/repo/daxp-plsql-core/parsers/dax_frame_parser_pkg.sql

@/home/robert/repo/daxp-plsql-core/codec/dax_tag_codec_pkg.sql
@/home/robert/repo/daxp-plsql-core/codec/dax_pair_codec_pks.sql
@/home/robert/repo/daxp-plsql-core/codec/dax_pair_codec_pkb.sql
@/home/robert/repo/daxp-plsql-core/codec/dax_preamble_codec_pks.sql
@/home/robert/repo/daxp-plsql-core/codec/dax_preamble_codec_pkb.sql
@/home/robert/repo/daxp-plsql-core/codec/dax_message_codec_pks.sql
@/home/robert/repo/daxp-plsql-core/codec/dax_message_codec_pkb.sql
@/home/robert/repo/daxp-plsql-core/codec/dax_frame_codec_pks.sql
@/home/robert/repo/daxp-plsql-core/codec/dax_frame_codec_pkb.sql

@/home/robert/repo/daxp-plsql-core/registries/DAX_SEMANTIC_REGISTRY_pkg.sql
@/home/robert/repo/daxp-plsql-core/registries/DAX_SEMANTIC_COLLECTOR_pkg.sql

@/home/robert/repo/daxp-plsql-core/factory/dax_preabmle_factory_pkg.sql
@/home/robert/repo/daxp-plsql-core/factory/dax_message_factory_pkg.sql
@/home/robert/repo/daxp-plsql-core/registries/dax_handler_registry_pkg.sql
@/home/robert/repo/daxp-plsql-core/tools/dax_message_decorator_pkg.sql
@/home/robert/repo/daxp-plsql-core/application/dax_engine_pks.sql
@/home/robert/repo/daxp-plsql-core/application/dax_engine_pkb.sql

DECLARE
    l_invalid VARCHAR2(4000);
BEGIN
    SELECT LISTAGG(object_name || ' (' || object_type || ')', ', ')
        WITHIN GROUP (ORDER BY object_name, object_type)
    INTO l_invalid
    FROM user_objects
    WHERE status <> 'VALID'
      AND object_type IN ('PACKAGE', 'PACKAGE BODY')
      AND object_name IN (
          'DAX_PROTOCOL_TYPES', 'DAX_CORE_CONSTANTS', 'DAX_CORE_MESSAGES', 'DAX_CORE_TAGS',
          'DAX_REFERENCE_MAPPER', 'DAX_REGISTRY_TYPES', 'DAX_SEMANTIC_REGISTRY',
          'DAX_SEMANTIC_COLLECTOR', 'DAX_LOGGER', 'DAX_PARSER_WIRE', 'DAX_TAG_PARSER',
          'DAX_PREAMBLE_PARSER', 'DAX_FRAME_PARSER', 'DAX_TAG_CODEC', 'DAX_PAIR_CODEC',
          'DAX_PREAMBLE_CODEC', 'DAX_MESSAGE_CODEC', 'DAX_FRAME_CODEC',
          'DAX_PREAMBLE_FACTORY', 'DAX_MESSAGE_FACTORY', 'DAX_HANDLER_REGISTRY',
          'DAX_MESSAGE_DECORATOR', 'DAX_ENGINE'
      );
    IF l_invalid IS NOT NULL THEN
        raise_application_error(-20999, 'Invalid DAXP packages: ' || l_invalid);
    END IF;
END;
/
PROMPT DAXP package installation complete.
