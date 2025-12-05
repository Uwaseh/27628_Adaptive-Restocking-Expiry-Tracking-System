------------------------------------------------------------
-- DATA RETRIEVAL QUERIES
-- Basic table viewing, joins, and row counting.
------------------------------------------------------------

SELECT * FROM product ORDER BY product_id;

SELECT * FROM stock_level ORDER BY product_id;

SELECT * FROM app_user ORDER BY user_id;

SELECT * FROM transaction_log ORDER BY transaction_id;

SELECT p.product_id, p.name, s.current_stock
FROM product p
JOIN stock_level s ON p.product_id = s.product_id
ORDER BY p.product_id;

SELECT 
    t.transaction_id,
    t.transaction_date,
    t.transaction_type,
    t.quantity,
    p.name AS product_name
FROM transaction_log t
JOIN product p ON t.product_id = p.product_id
ORDER BY t.transaction_id;

SELECT 'PRODUCT' AS table_name, COUNT(*) AS row_count FROM product
UNION ALL
SELECT 'STOCK_LEVEL', COUNT(*) FROM stock_level
UNION ALL
SELECT 'APP_USER', COUNT(*) FROM app_user
UNION ALL
SELECT 'TRANSACTION_LOG', COUNT(*) FROM transaction_log;
