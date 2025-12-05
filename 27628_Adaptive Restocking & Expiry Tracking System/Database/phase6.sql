BEGIN EXECUTE IMMEDIATE 'DROP TABLE error_log CASCADE CONSTRAINTS'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP SEQUENCE seq_error_log'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

CREATE TABLE error_log (
    error_id       NUMBER PRIMARY KEY,
    module_name    VARCHAR2(100),
    error_message  VARCHAR2(4000),
    backtrace      VARCHAR2(4000),
    log_timestamp  TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE SEQUENCE seq_error_log START WITH 1 INCREMENT BY 1;

------------------------------------------------------------
-- SEQUENCES FOR AUTO-IDS (if not already created)
------------------------------------------------------------
BEGIN EXECUTE IMMEDIATE 'CREATE SEQUENCE seq_transaction_log START WITH 100 INCREMENT BY 1'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'CREATE SEQUENCE seq_purchase_order START WITH 2000 INCREMENT BY 1'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'CREATE SEQUENCE seq_purchase_order_item START WITH 2000 INCREMENT BY 1'; EXCEPTION WHEN OTHERS THEN NULL; END;
/


-- Package body
------------------------------------------------------------
-- PACKAGE BODY
------------------------------------------------------------
CREATE OR REPLACE PACKAGE BODY ar_inventory_pkg AS

   ----------------------------------------------------------------
   -- PRIVATE HELPER: error logger implementation
   ----------------------------------------------------------------
   PROCEDURE log_error (
      p_module   IN VARCHAR2,
      p_message  IN VARCHAR2
   ) IS
   BEGIN
      INSERT INTO error_log (
         error_id, module_name, error_message, backtrace
      ) VALUES (
         seq_error_log.NEXTVAL,
         p_module,
         p_message,
         DBMS_UTILITY.format_error_backtrace
      );
      COMMIT;
   EXCEPTION
      WHEN OTHERS THEN
         -- In case logging itself fails
         NULL;
   END log_error;

   ----------------------------------------------------------------
   -- FUNCTIONS
   ----------------------------------------------------------------
   FUNCTION get_total_stock (
      p_product_id IN NUMBER
   ) RETURN NUMBER IS
      v_total NUMBER := 0;
   BEGIN
      SELECT NVL(SUM(quantity), 0)
        INTO v_total
        FROM stock_level
       WHERE product_id = p_product_id;

      RETURN v_total;
   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         RETURN 0;
      WHEN OTHERS THEN
         log_error('get_total_stock', SQLERRM);
         RETURN 0;
   END get_total_stock;


   FUNCTION is_below_reorder (
      p_product_id IN NUMBER
   ) RETURN CHAR IS
      v_total   NUMBER;
      v_reorder NUMBER;
   BEGIN
      v_total := get_total_stock(p_product_id);

      SELECT reorder_point
        INTO v_reorder
        FROM product
       WHERE product_id = p_product_id;

      IF v_total <= v_reorder THEN
         RETURN 'Y';
      ELSE
         RETURN 'N';
      END IF;
   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         RETURN 'N';
      WHEN OTHERS THEN
         log_error('is_below_reorder', SQLERRM);
         RETURN 'N';
   END is_below_reorder;


   FUNCTION get_product_value (
      p_product_id IN NUMBER
   ) RETURN NUMBER IS
      v_total_stock NUMBER;
      v_unit_cost   NUMBER;
   BEGIN
      SELECT unit_cost
        INTO v_unit_cost
        FROM product
       WHERE product_id = p_product_id;

      v_total_stock := get_total_stock(p_product_id);

      RETURN v_total_stock * v_unit_cost;
   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         RETURN 0;
      WHEN OTHERS THEN
         log_error('get_product_value', SQLERRM);
         RETURN 0;
   END get_product_value;


   FUNCTION get_vendor_total_orders (
      p_vendor_id IN NUMBER
   ) RETURN NUMBER IS
      v_total NUMBER := 0;
   BEGIN
      SELECT NVL(SUM(poi.quantity), 0)
        INTO v_total
        FROM purchase_order po
        JOIN purchase_order_item poi
          ON po.order_id = poi.order_id
       WHERE po.vendor_id = p_vendor_id;

      RETURN v_total;
   EXCEPTION
      WHEN OTHERS THEN
         log_error('get_vendor_total_orders', SQLERRM);
         RETURN 0;
   END get_vendor_total_orders;


   FUNCTION get_user_tx_count (
      p_user_id IN NUMBER
   ) RETURN NUMBER IS
      v_cnt NUMBER := 0;
   BEGIN
      SELECT COUNT(*)
        INTO v_cnt
        FROM transaction_log
       WHERE user_id = p_user_id;

      RETURN v_cnt;
   EXCEPTION
      WHEN OTHERS THEN
         log_error('get_user_tx_count', SQLERRM);
         RETURN 0;
   END get_user_tx_count;

   ----------------------------------------------------------------
   -- PROCEDURES
   ----------------------------------------------------------------
   PROCEDURE record_sale (
      p_product_id   IN  NUMBER,
      p_quantity     IN  NUMBER,
      p_user_id      IN  NUMBER,
      p_location_id  IN  NUMBER,
      p_new_stock    OUT NUMBER
   ) IS
      v_current_stock NUMBER;
   BEGIN
      IF p_quantity <= 0 THEN
         RAISE_APPLICATION_ERROR(-20003, 'Quantity must be positive for sale.');
      END IF;

      -- Check product exists
      BEGIN
         SELECT 1
           INTO v_current_stock
           FROM product
          WHERE product_id = p_product_id;
      EXCEPTION
         WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20002, 'Invalid product.');
      END;

      v_current_stock := get_total_stock(p_product_id);

      IF v_current_stock < p_quantity THEN
         RAISE_APPLICATION_ERROR(-20001, 'Insufficient stock.');
      END IF;

      SAVEPOINT before_sale;

      -- Decrease stock in specified location
      UPDATE stock_level
         SET quantity = quantity - p_quantity,
             last_updated = SYSDATE
       WHERE product_id  = p_product_id
         AND location_id = p_location_id;

      -- Transaction log (negative qty for sale)
      INSERT INTO transaction_log (
         transaction_id, product_id, user_id, location_id,
         transaction_type, quantity, tx_timestamp, notes
      ) VALUES (
         seq_transaction_log.NEXTVAL,
         p_product_id,
         p_user_id,
         p_location_id,
         'SALE',
         -p_quantity,
         SYSTIMESTAMP,
         'Recorded via record_sale'
      );

      p_new_stock := get_total_stock(p_product_id);

      COMMIT;
   EXCEPTION
      WHEN OTHERS THEN
         ROLLBACK TO before_sale;
         log_error('record_sale', SQLERRM);
         RAISE;
   END record_sale;


   PROCEDURE record_restock (
      p_product_id   IN  NUMBER,
      p_quantity     IN  NUMBER,
      p_user_id      IN  NUMBER,
      p_location_id  IN  NUMBER,
      p_new_stock    OUT NUMBER
   ) IS
      v_count NUMBER;
   BEGIN
      IF p_quantity <= 0 THEN
         RAISE_APPLICATION_ERROR(-20004, 'Restock quantity must be positive.');
      END IF;

      SAVEPOINT before_restock;

      -- ensure row exists or insert new
      SELECT COUNT(*)
        INTO v_count
        FROM stock_level
       WHERE product_id = p_product_id
         AND location_id = p_location_id;

      IF v_count = 0 THEN
         INSERT INTO stock_level (stock_id, product_id, location_id, quantity, last_updated)
         VALUES ((SELECT NVL(MAX(stock_id),0)+1 FROM stock_level),
                 p_product_id, p_location_id, p_quantity, SYSDATE);
      ELSE
         UPDATE stock_level
            SET quantity = quantity + p_quantity,
                last_updated = SYSDATE
          WHERE product_id = p_product_id
            AND location_id = p_location_id;
      END IF;

      INSERT INTO transaction_log (
         transaction_id, product_id, user_id, location_id,
         transaction_type, quantity, tx_timestamp, notes
      ) VALUES (
         seq_transaction_log.NEXTVAL,
         p_product_id,
         p_user_id,
         p_location_id,
         'RESTOCK',
         p_quantity,
         SYSTIMESTAMP,
         'Recorded via record_restock'
      );

      p_new_stock := get_total_stock(p_product_id);

      COMMIT;
   EXCEPTION
      WHEN OTHERS THEN
         ROLLBACK TO before_restock;
         log_error('record_restock', SQLERRM);
         RAISE;
   END record_restock;


   PROCEDURE adjust_stock (
      p_product_id   IN     NUMBER,
      p_location_id  IN     NUMBER,
      p_delta_qty    IN OUT NUMBER,
      p_user_id      IN     NUMBER
   ) IS
   BEGIN
      SAVEPOINT before_adjust;

      UPDATE stock_level
         SET quantity = quantity + p_delta_qty,
             last_updated = SYSDATE
       WHERE product_id  = p_product_id
         AND location_id = p_location_id;

      INSERT INTO transaction_log (
         transaction_id, product_id, user_id, location_id,
         transaction_type, quantity, tx_timestamp, notes
      ) VALUES (
         seq_transaction_log.NEXTVAL,
         p_product_id,
         p_user_id,
         p_location_id,
         'ADJUST',
         p_delta_qty,
         SYSTIMESTAMP,
         'Manual adjust_stock'
      );

      -- Example of IN OUT: we return new total stock via same param
      p_delta_qty := get_total_stock(p_product_id);

      COMMIT;
   EXCEPTION
      WHEN OTHERS THEN
         ROLLBACK TO before_adjust;
         log_error('adjust_stock', SQLERRM);
         RAISE;
   END adjust_stock;


   PROCEDURE transfer_stock (
      p_product_id      IN NUMBER,
      p_from_location   IN NUMBER,
      p_to_location     IN NUMBER,
      p_quantity        IN NUMBER,
      p_user_id         IN NUMBER
   ) IS
      v_total_at_source NUMBER;
   BEGIN
      IF p_quantity <= 0 THEN
         RAISE_APPLICATION_ERROR(-20005, 'Transfer quantity must be positive.');
      END IF;

      SAVEPOINT before_transfer;

      SELECT quantity
        INTO v_total_at_source
        FROM stock_level
       WHERE product_id  = p_product_id
         AND location_id = p_from_location;

      IF v_total_at_source < p_quantity THEN
         RAISE_APPLICATION_ERROR(-20001, 'Insufficient stock at source location.');
      END IF;

      -- decrease at source
      UPDATE stock_level
         SET quantity = quantity - p_quantity,
             last_updated = SYSDATE
       WHERE product_id  = p_product_id
         AND location_id = p_from_location;

      -- increase at destination
      MERGE INTO stock_level dst
      USING (SELECT p_product_id AS product_id, p_to_location AS location_id FROM dual) src
      ON (dst.product_id = src.product_id AND dst.location_id = src.location_id)
      WHEN MATCHED THEN
         UPDATE SET dst.quantity = dst.quantity + p_quantity,
                    dst.last_updated = SYSDATE
      WHEN NOT MATCHED THEN
         INSERT (stock_id, product_id, location_id, quantity, last_updated)
         VALUES ((SELECT NVL(MAX(stock_id),0)+1 FROM stock_level),
                 p_product_id, p_to_location, p_quantity, SYSDATE);

      -- log two transactions: ADJUST from + to
      INSERT INTO transaction_log (
         transaction_id, product_id, user_id, location_id,
         transaction_type, quantity, tx_timestamp, notes
      ) VALUES (
         seq_transaction_log.NEXTVAL,
         p_product_id, p_user_id, p_from_location,
         'ADJUST', -p_quantity, SYSTIMESTAMP,
         'Transfer out'
      );

      INSERT INTO transaction_log (
         transaction_id, product_id, user_id, location_id,
         transaction_type, quantity, tx_timestamp, notes
      ) VALUES (
         seq_transaction_log.NEXTVAL,
         p_product_id, p_user_id, p_to_location,
         'ADJUST', p_quantity, SYSTIMESTAMP,
         'Transfer in'
      );

      COMMIT;
   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         ROLLBACK TO before_transfer;
         log_error('transfer_stock', 'No stock row at source location.');
         RAISE;
      WHEN OTHERS THEN
         ROLLBACK TO before_transfer;
         log_error('transfer_stock', SQLERRM);
         RAISE;
   END transfer_stock;

   ----------------------------------------------------------------
   -- CURSOR + BULK
   ----------------------------------------------------------------

   -- Explicit cursor to loop products with low stock and print
   PROCEDURE report_low_stock_cursor IS
      CURSOR c_low IS
         SELECT p.product_id, p.name,
                SUM(s.quantity) AS total_stock,
                p.reorder_point
         FROM product p
         JOIN stock_level s ON p.product_id = s.product_id
         GROUP BY p.product_id, p.name, p.reorder_point
         HAVING SUM(s.quantity) <= p.reorder_point;

      v_rec c_low%ROWTYPE;
   BEGIN
      DBMS_OUTPUT.PUT_LINE('LOW STOCK REPORT (EXPLICIT CURSOR)');
      OPEN c_low;
      LOOP
         FETCH c_low INTO v_rec;
         EXIT WHEN c_low%NOTFOUND;
         DBMS_OUTPUT.PUT_LINE(
            'Product ' || v_rec.product_id || ' - ' || v_rec.name ||
            ' | Stock=' || v_rec.total_stock ||
            ' | Reorder=' || v_rec.reorder_point
         );
      END LOOP;
      CLOSE c_low;
   EXCEPTION
      WHEN OTHERS THEN
         log_error('report_low_stock_cursor', SQLERRM);
         RAISE;
   END report_low_stock_cursor;


   -- Bulk collect + FORALL: generate POs for all low-stock products
   PROCEDURE generate_reorders_bulk (
      p_created_by IN NUMBER
   ) IS
      TYPE t_product_ids IS TABLE OF NUMBER;
      TYPE t_vendor_ids  IS TABLE OF NUMBER;
      TYPE t_reorder_qty IS TABLE OF NUMBER;

      v_prod_ids   t_product_ids;
      v_vend_ids   t_vendor_ids;
      v_qtys       t_reorder_qty;

      v_order_id   purchase_order.order_id%TYPE;
   BEGIN
      -- Collect all products below reorder
      SELECT p.product_id,
             p.vendor_id,
             (2 * p.reorder_point - SUM(s.quantity)) AS qty_to_order
      BULK COLLECT INTO v_prod_ids, v_vend_ids, v_qtys
      FROM product p
      JOIN stock_level s ON p.product_id = s.product_id
      GROUP BY p.product_id, p.vendor_id, p.reorder_point
      HAVING SUM(s.quantity) < p.reorder_point;

      IF v_prod_ids.COUNT = 0 THEN
         RETURN;
      END IF;

      -- For each product, create a PO (simple demo: one PO per product)
      FOR i IN 1 .. v_prod_ids.COUNT LOOP
         INSERT INTO purchase_order (
            order_id, vendor_id, order_date, status, created_by
         ) VALUES (
            seq_purchase_order.NEXTVAL,
            v_vend_ids(i),
            SYSDATE,
            'PENDING',
            p_created_by
         )
         RETURNING order_id INTO v_order_id;

         INSERT INTO purchase_order_item (
            item_id, order_id, product_id, quantity, unit_price
         ) VALUES (
            seq_purchase_order_item.NEXTVAL,
            v_order_id,
            v_prod_ids(i),
            v_qtys(i),
            NULL
         );
      END LOOP;

      COMMIT;
   EXCEPTION
      WHEN OTHERS THEN
         log_error('generate_reorders_bulk', SQLERRM);
         ROLLBACK;
         RAISE;
   END generate_reorders_bulk;

END ar_inventory_pkg;
/


------------------------------------------------------------
-- Window Functions: ROW_NUMBER, RANK, DENSE_RANK
------------------------------------------------------------
-- Top-selling products with ranking
SELECT name,
       SUM(-quantity) AS total_sold,
       ROW_NUMBER() OVER (ORDER BY SUM(-quantity) DESC) AS rn,
       RANK()       OVER (ORDER BY SUM(-quantity) DESC) AS rnk,
       DENSE_RANK() OVER (ORDER BY SUM(-quantity) DESC) AS drnk
FROM product p
JOIN transaction_log t ON p.product_id = t.product_id
WHERE t.transaction_type = 'SALE'
GROUP BY name;

------------------------------------------------------------
-- LAG / LEAD: compare daily sales with previous/next day
------------------------------------------------------------
WITH daily_sales AS (
   SELECT TRUNC(tx_timestamp) AS sale_date,
          SUM(-quantity)      AS units_sold
   FROM transaction_log
   WHERE transaction_type = 'SALE'
   GROUP BY TRUNC(tx_timestamp)
)
SELECT sale_date,
       units_sold,
       LAG(units_sold)  OVER (ORDER BY sale_date) AS prev_day,
       LEAD(units_sold) OVER (ORDER BY sale_date) AS next_day
FROM daily_sales
ORDER BY sale_date;

------------------------------------------------------------
-- Aggregate with OVER (running total)
------------------------------------------------------------
SELECT p.name,
       t.tx_timestamp,
       -t.quantity AS units_sold,
       SUM(-t.quantity) OVER (
           PARTITION BY p.product_id
           ORDER BY t.tx_timestamp
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS running_total
FROM transaction_log t
JOIN product p ON t.product_id = p.product_id
WHERE t.transaction_type = 'SALE'
ORDER BY p.name, t.tx_timestamp;

------------------------------------------------------------
-- EXPLICIT CURSOR: LOW STOCK REPORT
------------------------------------------------------------
SET SERVEROUTPUT ON;

DECLARE
   CURSOR cur_low_stock IS
      SELECT p.product_id,
             p.name,
             SUM(s.quantity) AS total_stock,
             p.reorder_point
      FROM product p
      JOIN stock_level s ON p.product_id = s.product_id
      GROUP BY p.product_id, p.name, p.reorder_point
      HAVING SUM(s.quantity) <= p.reorder_point;

   v_pid       product.product_id%TYPE;
   v_name      product.name%TYPE;
   v_stock     NUMBER;
   v_reorder   NUMBER;

BEGIN
   DBMS_OUTPUT.PUT_LINE('=== LOW STOCK REPORT (Explicit Cursor) ===');

   OPEN cur_low_stock;

   LOOP
      FETCH cur_low_stock INTO v_pid, v_name, v_stock, v_reorder;
      EXIT WHEN cur_low_stock%NOTFOUND;

      DBMS_OUTPUT.PUT_LINE(
         'Product ' || v_pid || ' - ' || v_name ||
         ' | Stock = ' || v_stock ||
         ' | Reorder Point = ' || v_reorder
      );
   END LOOP;

   CLOSE cur_low_stock;
END;
/


------------------------------------------------------------
-- EXPLICIT CURSOR: LOW STOCK REPORT
------------------------------------------------------------
SET SERVEROUTPUT ON;

DECLARE
   CURSOR cur_low_stock IS
      SELECT p.product_id,
             p.name,
             SUM(s.quantity) AS total_stock,
             p.reorder_point
      FROM product p
      JOIN stock_level s ON p.product_id = s.product_id
      GROUP BY p.product_id, p.name, p.reorder_point
      HAVING SUM(s.quantity) <= p.reorder_point;

   v_pid       product.product_id%TYPE;
   v_name      product.name%TYPE;
   v_stock     NUMBER;
   v_reorder   NUMBER;

BEGIN
   DBMS_OUTPUT.PUT_LINE('=== LOW STOCK REPORT (Explicit Cursor) ===');

   OPEN cur_low_stock;

   LOOP
      FETCH cur_low_stock INTO v_pid, v_name, v_stock, v_reorder;
      EXIT WHEN cur_low_stock%NOTFOUND;

      DBMS_OUTPUT.PUT_LINE(
         'Product ' || v_pid || ' - ' || v_name ||
         ' | Stock = ' || v_stock ||
         ' | Reorder Point = ' || v_reorder
      );
   END LOOP;

   CLOSE cur_low_stock;
END;
/


------------------------------------------------------------
-- BULK COLLECT: LIST ALL LOW STOCK PRODUCTS
------------------------------------------------------------
SET SERVEROUTPUT ON;

DECLARE
   TYPE t_prod_ids  IS TABLE OF NUMBER;
   TYPE t_qtys      IS TABLE OF NUMBER;
   TYPE t_names     IS TABLE OF VARCHAR2(100);

   v_prod_ids t_prod_ids;
   v_qtys     t_qtys;
   v_names    t_names;

BEGIN
   SELECT p.product_id,
          SUM(s.quantity),
          p.name
   BULK COLLECT INTO v_prod_ids, v_qtys, v_names
   FROM product p
   JOIN stock_level s ON p.product_id = s.product_id
   GROUP BY p.product_id, p.name, p.reorder_point
   HAVING SUM(s.quantity) <= p.reorder_point;

   DBMS_OUTPUT.PUT_LINE('=== BULK LOW-STOCK RESULTS ===');

   FOR i IN 1 .. v_prod_ids.COUNT LOOP
      DBMS_OUTPUT.PUT_LINE(
         'Product ' || v_prod_ids(i) ||
         ' - ' || v_names(i) ||
         ' | Stock = ' || v_qtys(i)
      );
   END LOOP;
END;
/


--Function tested
 DBMS_OUTPUT.PUT_LINE('Is product 101 below reorder? ' || v_flag);

    -- Test get_product_value()
    v_value := ar_inventory_pkg.get_product_value(101);
    DBMS_OUTPUT.PUT_LINE('Inventory value for product 101 = ' || v_value);

    -- Test get_vendor_total_orders()
    v_vendor_qty := ar_inventory_pkg.get_vendor_total_orders(1);
    DBMS_OUTPUT.PUT_LINE('Vendor 1 total ordered quantity = ' || v_vendor_qty);

    -- Test get_user_tx_count()
    v_user_count := ar_inventory_pkg.get_user_tx_count(3);
    DBMS_OUTPUT.PUT_LINE('User 3 total transactions = ' || v_user_count);

END;
/
