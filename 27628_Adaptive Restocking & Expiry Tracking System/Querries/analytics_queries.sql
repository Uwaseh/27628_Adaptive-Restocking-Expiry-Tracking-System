------------------------------------------------------------
-- ANALYTICS & REPORTING QUERIES
-- Includes GROUP BY, ranking, window functions, and aggregates.
------------------------------------------------------------

SELECT 
    p.product_id,
    p.name,
    SUM(-t.quantity) AS total_units_sold
FROM transaction_log t
JOIN product p ON t.product_id = p.product_id
WHERE t.transaction_type = 'SALE'
GROUP BY p.product_id, p.name
ORDER BY total_units_sold DESC;

WITH sales_summary AS (
    SELECT 
        p.product_id,
        p.name AS product_name,
        SUM(-t.quantity) AS total_sold
    FROM product p
    JOIN transaction_log t ON p.product_id = t.product_id
    WHERE t.transaction_type = 'SALE'
    GROUP BY p.product_id, p.name
)
SELECT
    product_id,
    product_name,
    total_sold,
    ROW_NUMBER() OVER (ORDER BY total_sold DESC) AS row_num,
    RANK()       OVER (ORDER BY total_sold DESC) AS rank_num,
    DENSE_RANK() OVER (ORDER BY total_sold DESC) AS dense_rank_num
FROM sales_summary;

SELECT 
    s.product_id,
    p.name,
    s.current_stock,
    LAG(s.current_stock, 1) OVER (PARTITION BY s.product_id ORDER BY s.product_id) AS prev_stock
FROM stock_level s
JOIN product p ON s.product_id = p.product_id;

SELECT
    TO_CHAR(t.transaction_date, 'YYYY-MM') AS year_month,
    SUM(-t.quantity) AS total_sales
FROM transaction_log t
WHERE t.transaction_type = 'SALE'
GROUP BY TO_CHAR(t.transaction_date, 'YYYY-MM')
ORDER BY year_month;

SELECT
    p.vendor_id,
    SUM(-t.quantity) AS units_sold
FROM transaction_log t
JOIN product p ON t.product_id = p.product_id
WHERE t.transaction_type = 'SALE'
GROUP BY p.vendor_id
ORDER BY units_sold DESC;

SELECT
    t.transaction_id,
    t.product_id,
    t.quantity,
    SUM(-t.quantity) OVER (ORDER BY t.transaction_id) AS running_total_sales
FROM transaction_log t
WHERE t.transaction_type = 'SALE';
