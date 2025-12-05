------------------------------------------------------------
-- 1. HOLIDAY MANAGEMENT
------------------------------------------------------------
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE holiday_calendar CASCADE CONSTRAINTS';
EXCEPTION
    WHEN OTHERS THEN NULL;
END;
/

CREATE TABLE holiday_calendar (
    holiday_date   DATE        PRIMARY KEY,
    description    VARCHAR2(200)
);
/

-- EXAMPLE: upcoming month holidays (adjust dates as needed)
INSERT INTO holiday_calendar (holiday_date, description)
VALUES (DATE '2025-01-01', 'New Year Day');

INSERT INTO holiday_calendar (holiday_date, description)
VALUES (DATE '2025-01-16', 'Example Public Holiday');

COMMIT;


------------------------------------------------------------
-- 2. AUDIT LOG TABLE
------------------------------------------------------------
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE dml_audit_log CASCADE CONSTRAINTS';
EXCEPTION
    WHEN OTHERS THEN NULL;
END;
/

CREATE TABLE dml_audit_log (
    audit_id      NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    table_name    VARCHAR2(30),
    operation     VARCHAR2(10),
    db_username   VARCHAR2(50),
    app_user_id   NUMBER,
    app_user_role VARCHAR2(30),
    attempt_time  TIMESTAMP DEFAULT SYSTIMESTAMP,
    allowed_flag  CHAR(1),        -- 'Y' or 'N'
    reason        VARCHAR2(400),
    pk_info       VARCHAR2(1000)
);
/
------------------------------------------------------------
-- 3. AUDIT LOGGING PROCEDURE
------------------------------------------------------------
CREATE OR REPLACE PROCEDURE log_dml_audit (
    p_table_name   IN VARCHAR2,
    p_operation    IN VARCHAR2,
    p_allowed_flag IN CHAR,
    p_reason       IN VARCHAR2,
    p_pk_info      IN VARCHAR2,
    p_app_user_id  IN NUMBER DEFAULT NULL
) AS
    v_db_user   VARCHAR2(50);
    v_role      VARCHAR2(30);
BEGIN
    v_db_user := SYS_CONTEXT('USERENV', 'SESSION_USER');

    IF p_app_user_id IS NOT NULL THEN
        BEGIN
            SELECT role
            INTO   v_role
            FROM   app_user
            WHERE  user_id = p_app_user_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                v_role := 'UNKNOWN';
        END;
    ELSE
        v_role := NULL;
    END IF;

    INSERT INTO dml_audit_log (
        table_name, operation, db_username,
        app_user_id, app_user_role,
        allowed_flag, reason, pk_info
    ) VALUES (
        p_table_name,
        p_operation,
        v_db_user,
        p_app_user_id,
        v_role,
        p_allowed_flag,
        p_reason,
        p_pk_info
    );
END;
/

------------------------------------------------------------
-- 4. RESTRICTION CHECK FUNCTION
------------------------------------------------------------
CREATE OR REPLACE FUNCTION is_dml_allowed (
    p_app_user_id IN NUMBER,         -- can be NULL if unknown
    p_table_name  IN VARCHAR2,
    p_operation   IN VARCHAR2,
    p_reason      OUT VARCHAR2
) RETURN BOOLEAN AS
    v_role       VARCHAR2(30) := 'EMPLOYEE';
    v_today      DATE := TRUNC(SYSDATE);
    v_dow        VARCHAR2(3);
    v_is_weekday BOOLEAN := FALSE;
    v_is_holiday BOOLEAN := FALSE;
    v_cnt        NUMBER;
BEGIN
    -- Get logical role if user known
    IF p_app_user_id IS NOT NULL THEN
        BEGIN
            SELECT role
            INTO   v_role
            FROM   app_user
            WHERE  user_id = p_app_user_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                v_role := 'EMPLOYEE';
        END;
    END IF;

    -- Admin bypass
    IF UPPER(v_role) = 'ADMIN' THEN
        p_reason := 'Admin user – restriction bypassed.';
        RETURN TRUE;
    END IF;

    -- Day-of-week check (Mon–Fri)
    v_dow := TO_CHAR(v_today, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH');
    IF v_dow IN ('MON', 'TUE', 'WED', 'THU', 'FRI') THEN
        v_is_weekday := TRUE;
    END IF;

    -- Holiday check
    SELECT COUNT(*)
    INTO   v_cnt
    FROM   holiday_calendar
    WHERE  holiday_date = v_today;

    IF v_cnt > 0 THEN
        v_is_holiday := TRUE;
    END IF;

    IF v_is_holiday THEN
        p_reason := 'Operation blocked: today is a PUBLIC HOLIDAY.';
        RETURN FALSE;
    ELSIF v_is_weekday THEN
        p_reason := 'Operation blocked: employees cannot ' || p_operation ||
                    ' on weekdays (Mon–Fri).';
        RETURN FALSE;
    ELSE
        p_reason := 'Operation allowed: weekend and not a holiday.';
        RETURN TRUE;
    END IF;
END;
/



