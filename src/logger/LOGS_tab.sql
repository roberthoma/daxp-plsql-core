CREATE TABLE logs (
    log_id      NUMBER GENERATED ALWAYS AS IDENTITY,
    logged_at   TIMESTAMP(6) WITH TIME ZONE DEFAULT SYSTIMESTAMP NOT NULL,
    log_level   NUMBER(2) NOT NULL,
    source      VARCHAR2(200 CHAR),
    message     CLOB,
    CONSTRAINT logs_pk PRIMARY KEY (log_id),
    CONSTRAINT logs_level_ck CHECK (log_level IN (10, 20, 30, 40, 50))
);
