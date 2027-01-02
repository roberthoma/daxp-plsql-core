-- Run as the DAXP schema owner with SQL*Plus or SQLcl.
-- On a fresh src/schema, run @/home/robert/repo/daxp-plsql-core/logger/LOGS_tab.sql first.
WHENEVER SQLERROR EXIT SQL.SQLCODE
WHENEVER OSERROR EXIT FAILURE
SET DEFINE OFF

declare
   l_exists pls_integer;
begin
   select count(*)
     into l_exists
     from user_tables
    where table_name = 'LOGS';
   if l_exists = 0 then
      raise_application_error(
         -20999,
         'Install logger/LOGS_tab.sql before installing the packages'
      );
   end if;
end;
/

@/home/robert/repo/daxp-plsql-core/src/model/DAX_PROTOCOL_TYPES_pks.sql
@/home/robert/repo/daxp-plsql-core/src/datatype/DAX_DATA_TYPE_pkg.sql
@/home/robert/repo/daxp-plsql-core/src/application/DAX_CORE_CONSTANTS_pks.sql
@/home/robert/repo/daxp-plsql-core/src/application/DAX_CORE_MESSAGES_pks.sql
@/home/robert/repo/daxp-plsql-core/src/application/DAX_CORE_TAGS_pks.sql
@/home/robert/repo/daxp-plsql-core/src/application/DAX_CORE_TAGS_pkb.sql

@/home/robert/repo/daxp-plsql-core/src/mapper/DAX_REFERENCE_MAPPER_pks.sql
@/home/robert/repo/daxp-plsql-core/src/mapper/DAX_REFERENCE_MAPPER_pkb.sql
@/home/robert/repo/daxp-plsql-core/src/registries/DAX_REGISTRY_TYPES_pkg.sql

@/home/robert/repo/daxp-plsql-core/src/logger/DAX_LOGGER_pks.sql
@/home/robert/repo/daxp-plsql-core/src/logger/DAX_LOGGER_pkb.sql

@/home/robert/repo/daxp-plsql-core/src/datatype/DAX_DATA_TYPE_pkg.sql

@/home/robert/repo/daxp-plsql-core/src/parsers/DAX_PARSER_WIRE_pkg.sql
@/home/robert/repo/daxp-plsql-core/src/parsers/DAX_TAG_PARSER_pks.sql
@/home/robert/repo/daxp-plsql-core/src/parsers/DAX_TAG_PARSER_pkb.sql
@/home/robert/repo/daxp-plsql-core/src/parsers/DAX_PREAMBLE_PARSER_pkg.sql
@/home/robert/repo/daxp-plsql-core/src/parsers/DAX_FRAME_PARSER_pkg.sql

@/home/robert/repo/daxp-plsql-core/src/codec/DAX_TAG_CODEC_pkg.sql
@/home/robert/repo/daxp-plsql-core/src/codec/DAX_PAIR_CODEC_pks.sql
@/home/robert/repo/daxp-plsql-core/src/codec/DAX_PAIR_CODEC_pkb.sql
@/home/robert/repo/daxp-plsql-core/src/codec/DAX_PREAMBLE_CODEC_pks.sql
@/home/robert/repo/daxp-plsql-core/src/codec/DAX_PREAMBLE_CODEC_pkb.sql
@/home/robert/repo/daxp-plsql-core/src/codec/DAX_MESSAGE_CODEC_pks.sql
@/home/robert/repo/daxp-plsql-core/src/codec/DAX_MESSAGE_CODEC_pkb.sql
@/home/robert/repo/daxp-plsql-core/src/codec/DAX_FRAME_CODEC_pks.sql
@/home/robert/repo/daxp-plsql-core/src/codec/DAX_FRAME_CODEC_pkb.sql

@/home/robert/repo/daxp-plsql-core/src/registries/DAX_SEMANTIC_REGISTRY_pkg.sql
@/home/robert/repo/daxp-plsql-core/src/registries/DAX_SEMANTIC_COLLECTOR_pkg.sql

@/home/robert/repo/daxp-plsql-core/src/factory/DAX_PREABMLE_FACTORY_pkg.sql
@/home/robert/repo/daxp-plsql-core/src/factory/DAX_MESSAGE_FACTORY_pkg.sql
@/home/robert/repo/daxp-plsql-core/src/registries/DAX_HANDLER_REGISTRY_pkg.sql
@/home/robert/repo/daxp-plsql-core/src/decorator/DAX_MESSAGE_DECORATOR_pkg.sql
@/home/robert/repo/daxp-plsql-core/src/application/DAX_ENGINE_pks.sql
@/home/robert/repo/daxp-plsql-core/src/application/DAX_ENGINE_pkb.sql

declare
   l_invalid varchar2(4000);
begin
   select
      listagg(object_name
              || ' ('
              || object_type
              || ')',
              ', ') within group(
       order by object_name,
                object_type)
     into l_invalid
     from user_objects
    where status <> 'VALID'
      and object_type in ( 'PACKAGE',
                           'PACKAGE BODY' )
      and object_name in ( 'DAX_PROTOCOL_TYPES',
                           'DAX_DATA_TYPE',
                           'DAX_CORE_CONSTANTS',
                           'DAX_CORE_MESSAGES',
                           'DAX_CORE_TAGS',
                           'DAX_REFERENCE_MAPPER',
                           'DAX_REGISTRY_TYPES',
                           'DAX_SEMANTIC_REGISTRY',
                           'DAX_SEMANTIC_COLLECTOR',
                           'DAX_LOGGER',
                           'DAX_PARSER_WIRE',
                           'DAX_TAG_PARSER',
                           'DAX_PREAMBLE_PARSER',
                           'DAX_FRAME_PARSER',
                           'DAX_TAG_CODEC',
                           'DAX_PAIR_CODEC',
                           'DAX_PREAMBLE_CODEC',
                           'DAX_MESSAGE_CODEC',
                           'DAX_FRAME_CODEC',
                           'DAX_PREAMBLE_FACTORY',
                           'DAX_MESSAGE_FACTORY',
                           'DAX_HANDLER_REGISTRY',
                           'DAX_MESSAGE_DECORATOR',
                           'DAX_ENGINE' );
   if l_invalid is not null then
      raise_application_error(
         -20999,
         'Invalid DAXP packages: ' || l_invalid
      );
   end if;
end;
/
pro    DAXP package installation complete.