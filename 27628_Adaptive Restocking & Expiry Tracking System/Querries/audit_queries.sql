------------------------------------------------------------
-- AUDIT LOG QUERIES
-- Used to verify trigger enforcement and DML restrictions.
------------------------------------------------------------

SELECT *
FROM dml_audit_log
ORDER BY audit_id DESC;

SELECT *
FROM dml_audit_log
WHERE allowed_flag = 'N'
ORDER BY attempt_time DESC;

SELECT *
FROM dml_audit_log
WHERE allowed_flag = 'Y'
ORDER BY attempt_time DESC;

SELECT 
    table_name,
    operation,
    COUNT(*) AS total_operations
FROM dml_audit_log
GROUP BY table_name, operation
ORDER BY table_name, operation;

SELECT *
FROM dml_audit_log
WHERE reason LIKE '%Weekend%'
ORDER BY attempt_time DESC;

SELECT *
FROM dml_audit_log
WHERE reason LIKE '%HOLIDAY%'
ORDER BY attempt_time DESC;

SELECT *
FROM dml_audit_log
ORDER BY attempt_time DESC
FETCH FIRST 10 ROWS ONLY;
