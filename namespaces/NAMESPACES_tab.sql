create table namespaces
(
    id           number(10)         not null,
    tag_prefix   varchar2(128 char) not null,
    symbol       varchar2(128 char) not null,
    description  varchar2(1000 char),

    constraint namespaces_pk primary key (id),
    constraint namespaces_symbol_uk unique (symbol),
    constraint namespaces_tag_prefix_uk unique (tag_prefix)
);