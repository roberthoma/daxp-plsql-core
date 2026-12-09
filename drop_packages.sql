-- Connect as the DAXP schema owner before running this script.
-- Drops every package and its body in that schema. Oracle DDL commits implicitly.
DECLARE
    l_owner VARCHAR2(128) := SYS_CONTEXT('USERENV', 'SESSION_USER');
BEGIN
    IF SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') <> l_owner THEN
        raise_application_error(-20000, 'Connect as the schema owner before dropping packages');
    END IF;

    FOR pkg IN (
        SELECT object_name
        FROM user_objects
        WHERE object_type = 'PACKAGE'
    ) LOOP
        BEGIN
            EXECUTE IMMEDIATE 'DROP PACKAGE "' || REPLACE(l_owner, '"', '""')
                || '"."' || REPLACE(pkg.object_name, '"', '""') || '"';
        EXCEPTION
            WHEN OTHERS THEN
                IF SQLCODE <> -4043 THEN
                    RAISE;
                END IF;
        END;
    END LOOP;
END;
/
