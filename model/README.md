# Shared protocol types

`dax_protocol_types` is the common PL/SQL model for subsequent codecs and parsers.
It is a specification-only package with no dependencies and no package body.

Install from the project root in SQL*Plus, SQLcl, or SQL Developer script mode:

```sql
@model/dax_protocol_types_pks.sql
@mapper/dax_reference_mapper_pks.sql
@mapper/dax_reference_mapper_pkb.sql
@parsers/dax_tag_parser_pks.sql
@parsers/dax_tag_parser_pkb.sql
@parsers/dax_tag_parser_test.sql
@model/dax_protocol_types_test.sql
```

Replacing the shared specification invalidates dependent packages; recompile them
in dependency order. No schema-level SQL object types or tables are created.

| Java source | Shared PL/SQL type |
| --- | --- |
| DaxTag | tag_t, tag_list_t |
| DaxPair and typed subclasses | pair_t, pair_list_t, pair_map_t |
| DaxPreamble | preamble_t |
| DaxHead | head_t |
| DaxBody | body_t, block_t, block_map_t, block_reference_map_t |
| DaxTrailer | trailer_t |
| DaxMessage | message_t, message_list_t |
| DaxFrame | frame_t |

`dax_tag_parser.tag_t` and `tag_list_t` alias these shared types, retaining the
existing parser interface. New packages should refer directly to the shared types.

Pairs use a value_kind discriminator and a corresponding value field. Character
values use TEXT; enum data type codes use DATATYPE. TAG_SET uses a tag list as its
storage: codecs must remove duplicates to implement Java Set behavior. Text is
limited to 32767 bytes; CLOB values and arbitrary Java object values are outside
this initial model. NUMBER does not reproduce every Java floating-point value.
An empty Oracle string is NULL; an empty string value cannot be distinguished
from a Java null value using text_value alone.

Pair maps and block reference maps use the same canonical key:
`namespace_id:tag_id`, with signed ASCII decimal integers and no spaces or plus
signs (e.g. `0:1` or `101:200`). Generate numeric strings independently of session
NLS settings. The maximum key length is 23 characters for two signed 32-bit IDs.
Associative maps do not preserve Java LinkedHashMap insertion order; pair_list_t
is available where wire order matters. Keep NLS settings stable when using maps.

Body blocks have zero-based IDs, matching Java. Lists are one-based nested tables;
call EXTEND before assigning an element. Frame messages and pair tag-set lists
start initialized and empty. Standalone list variables must be initialized with
the corresponding shared type constructor. Associative maps start empty.

Preamble defaults mirror the Java source at generation: CHR(1), protocol version
`0.8beta`, message count -1, namespace ID -1, and NULL encoding. Protocol version
is a snapshot and should be updated alongside DaxNamespaceConfig.

This package defines data shapes, not Java methods or constructors. Codecs and
factories must enforce tag validity, discriminator consistency, set uniqueness,
operator selection (`^` for a Java null pair), message type/checksum defaults,
block count synchronization, and version normalization. A fresh message record
contains empty maps; it does not insert the Java constructor's header/trailer
pairs. No duplicated checksum or count fields are maintained outside those maps.

The smoke test checks shared parser type compatibility and nested frame/message
storage. Oracle compilation and execution have not been performed during generation.
