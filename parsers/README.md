# DAX tag parser

PL/SQL port of `org.daxprotocol.core.parsers.DaxTagParser`.

Install `model/dax_protocol_types_pks.sql` and the existing
`mapper/dax_reference_mapper_pks.sql` and body first, then
run these scripts from this directory in SQL*Plus, SQLcl, or SQL Developer script mode:

```sql
@dax_tag_parser_pks.sql
@dax_tag_parser_pkb.sql
@dax_tag_parser_test.sql
```

Example:

```sql
DECLARE
    l_namespaces dax_reference_mapper.mapper_t;
    l_tag dax_tag_parser.tag_t;
BEGIN
    dax_reference_mapper.initialize(l_namespaces, 101);
    dax_reference_mapper.registerPredefined(l_namespaces, '$', 0);
    l_tag := dax_tag_parser.parseDaxTag('CRM:100', 4, l_namespaces);
    DBMS_OUTPUT.PUT_LINE(l_tag.namespace_id || ':' || l_tag.tag_id); -- 101:100
END;
/
```

The caller supplies and retains the namespace mapper, equivalent to the Java
constructor dependency. New namespaces receive IDs from that mapper. Register
`$` with ID 0 explicitly if core-prefix syntax is needed; Java's namespace mapper
does not itself seed predefined mappings. Symbols are not normalized or stripped
of dollar signs. Keep the reference mapper's NLS settings at BINARY.

`tag_t` replaces DaxTag and contains namespace_id and tag_id. Namespace 0 is core;
negative namespace IDs are rejected, as in the Java DaxTag factories. Lists are
initialized nested tables, indexed from 1, retaining order and duplicates.

Behavior follows the implementation: ASCII controls/spaces through code 32 are
trimmed or ignored in numeric IDs, so `1 2` becomes 12. Digits must be ASCII 0-9;
signs are rejected. Integer arithmetic wraps at 32 bits like Java. Empty list
tokens are skipped. Namespace registration performed before a later list error
remains in the caller's mapper (NOCOPY), like Java's shared mapper.

Oracle treats empty strings as NULL, so an empty single tag gets the null-input
error. Input is VARCHAR2, limited to 32767 bytes; CLOB parsing is not implemented.
Sequence bounds are zero-based with exclusive end, measured in Oracle characters
rather than Java UTF-16 code units. The port assumes an ASCII-compatible database
character set. Parser failures use application error codes -20101 through -20107;
reference mapper failures retain its -200xx codes.

The parser uses local protocol separator literals (`:` and `;`) and therefore
does not require the constants package. This also avoids its current oversized
namespace description initializer. No package body initialization is needed.

Compilation and smoke tests require an Oracle database and have not been run
as part of generation.

The parser tag types are compatibility aliases for `dax_protocol_types.tag_t`
and `dax_protocol_types.tag_list_t`. Recompile the parser specification and body
after installing or replacing the shared types package.

## Preamble and frame parsers

Install the model, namespace mapper, tag parser, core constants, and core tags
first. Install the LOGS table and dax_logger package before running the frame
test. Then run these scripts from this directory:

```sql
@dax_parser_wire_pkg.sql
@dax_preamble_parser_pkg.sql
@dax_frame_parser_pkg.sql
@dax_frame_parser_test.sql
```

Use `dax_preamble_parser.parse_preamble` to read only the preamble. The frame parser
uses the same preamble parser and continues from the returned body offset.
