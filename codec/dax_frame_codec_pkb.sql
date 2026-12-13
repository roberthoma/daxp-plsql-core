-- Copyright 2026 DAXPARC Robert Homa
-- SPDX-License-Identifier: Apache-2.0
CREATE OR REPLACE PACKAGE BODY dax_frame_codec AS
    FUNCTION encode(
        p_frame IN dax_protocol_types.frame_t,
        p_namespace_mapper IN dax_reference_mapper.mapper_t
    ) RETURN CLOB IS
        l_preamble dax_protocol_types.preamble_t := p_frame.preamble;
        l_wire CLOB;
        l_index PLS_INTEGER;
    BEGIN
        l_preamble.msg_cnt := p_frame.messages.COUNT;
        l_wire := dax_preamble_codec.encode(l_preamble, p_namespace_mapper);

        l_index := p_frame.messages.FIRST;
        WHILE l_index IS NOT NULL LOOP
            l_wire := l_wire || dax_message_codec.encode(
                p_frame.messages(l_index), l_preamble, p_namespace_mapper
            );
            l_index := p_frame.messages.NEXT(l_index);
        END LOOP;

        RETURN l_wire;
    END encode;
END dax_frame_codec;
/
SHOW ERRORS PACKAGE BODY dax_frame_codec
