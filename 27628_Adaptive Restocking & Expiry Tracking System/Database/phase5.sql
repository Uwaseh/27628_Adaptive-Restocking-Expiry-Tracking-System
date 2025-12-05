CREATE TABLE app_user (
    user_id        NUMBER        CONSTRAINT pk_app_user PRIMARY KEY,
    first_name     VARCHAR2(50)  NOT NULL,
    last_name      VARCHAR2(50)  NOT NULL,
    role           VARCHAR2(30)  NOT NULL,
    email          VARCHAR2(100) NOT NULL,
    phone          VARCHAR2(20),
    password_hash  VARCHAR2(255),
    status         VARCHAR2(10)  DEFAULT 'ACTIVE' NOT NULL,
    created_at     DATE          DEFAULT SYSDATE NOT NULL,
    CONSTRAINT uq_app_user_email UNIQUE (email),
    CONSTRAINT ck_app_user_status CHECK (status IN ('ACTIVE','INACTIVE'))
);

------------------------------------------------------------
-- CATEGORY (product categories)
------------------------------------------------------------
CREATE TABLE category (
    category_id    NUMBER        CONSTRAINT pk_category PRIMARY KEY,
    category_name  VARCHAR2(100) NOT NULL,
    description    VARCHAR2(255),
    CONSTRAINT uq_category_name UNIQUE (category_name)
);

------------------------------------------------------------
-- VENDOR (suppliers)
------------------------------------------------------------
CREATE TABLE vendor (
    vendor_id      NUMBER        CONSTRAINT pk_vendor PRIMARY KEY,
    vendor_name    VARCHAR2(150) NOT NULL,
    email          VARCHAR2(100),
    phone          VARCHAR2(20),
    city           VARCHAR2(100),
    country        VARCHAR2(100) DEFAULT 'Rwanda' NOT NULL,
    active_flag    CHAR(1)       DEFAULT 'Y' NOT NULL,
    CONSTRAINT ck_vendor_active CHECK (active_flag IN ('Y','N'))
);

------------------------------------------------------------
-- LOCATION (storage / branches)
------------------------------------------------------------
CREATE TABLE location (
    location_id    NUMBER        CONSTRAINT pk_location PRIMARY KEY,
    location_name  VARCHAR2(100) NOT NULL,
    address        VARCHAR2(255),
    city           VARCHAR2(100),
    description    VARCHAR2(255)
);

------------------------------------------------------------
-- PRODUCT
------------------------------------------------------------
CREATE TABLE product (
    product_id     NUMBER        CONSTRAINT pk_product PRIMARY KEY,
    name           VARCHAR2(150) NOT NULL,
    description    VARCHAR2(255),
    category_id    NUMBER        NOT NULL,
    vendor_id      NUMBER        NOT NULL,
    unit           VARCHAR2(20)  DEFAULT 'pcs' NOT NULL,
    reorder_point  NUMBER        DEFAULT 10 NOT NULL,
    unit_cost      NUMBER(10,2)  NOT NULL,
    active_flag    CHAR(1)       DEFAULT 'Y' NOT NULL,
    CONSTRAINT fk_product_category
        FOREIGN KEY (category_id) REFERENCES category(category_id),
    CONSTRAINT fk_product_vendor
        FOREIGN KEY (vendor_id) REFERENCES vendor(vendor_id),
    CONSTRAINT ck_product_reorder CHECK (reorder_point >= 0),
    CONSTRAINT ck_product_active CHECK (active_flag IN ('Y','N'))
);

------------------------------------------------------------
-- STOCK_LEVEL
------------------------------------------------------------
CREATE TABLE stock_level (
    stock_id       NUMBER        CONSTRAINT pk_stock_level PRIMARY KEY,
    product_id     NUMBER        NOT NULL,
    location_id    NUMBER        NOT NULL,
    quantity       NUMBER        DEFAULT 0 NOT NULL,
    last_updated   DATE          DEFAULT SYSDATE NOT NULL,
    CONSTRAINT fk_stock_product
        FOREIGN KEY (product_id) REFERENCES product(product_id),
    CONSTRAINT fk_stock_location
        FOREIGN KEY (location_id) REFERENCES location(location_id),
    CONSTRAINT ck_stock_quantity CHECK (quantity >= 0),
    CONSTRAINT uq_stock_prod_loc UNIQUE (product_id, location_id)
);

------------------------------------------------------------
-- PURCHASE_ORDER (header)
------------------------------------------------------------
CREATE TABLE purchase_order (
    order_id       NUMBER        CONSTRAINT pk_purchase_order PRIMARY KEY,
    vendor_id      NUMBER        NOT NULL,
    order_date     DATE          DEFAULT SYSDATE NOT NULL,
    status         VARCHAR2(20)  DEFAULT 'PENDING' NOT NULL,
    created_by     NUMBER        NOT NULL,
    comments       VARCHAR2(255),
    CONSTRAINT fk_po_vendor
        FOREIGN KEY (vendor_id) REFERENCES vendor(vendor_id),
    CONSTRAINT fk_po_user
        FOREIGN KEY (created_by) REFERENCES app_user(user_id),
    CONSTRAINT ck_po_status CHECK (status IN ('PENDING','APPROVED','RECEIVED','CANCELLED'))
);

------------------------------------------------------------
-- PURCHASE_ORDER_ITEM (lines)
------------------------------------------------------------
CREATE TABLE purchase_order_item (
    item_id        NUMBER        CONSTRAINT pk_po_item PRIMARY KEY,
    order_id       NUMBER        NOT NULL,
    product_id     NUMBER        NOT NULL,
    quantity       NUMBER        NOT NULL,
    unit_price     NUMBER(10,2),
    CONSTRAINT fk_poi_order
        FOREIGN KEY (order_id) REFERENCES purchase_order(order_id),
    CONSTRAINT fk_poi_product
        FOREIGN KEY (product_id) REFERENCES product(product_id),
    CONSTRAINT ck_poi_quantity CHECK (quantity > 0)
);

------------------------------------------------------------
-- TRANSACTION_LOG (sales/restock/adjust)
------------------------------------------------------------
CREATE TABLE transaction_log (
    transaction_id   NUMBER        CONSTRAINT pk_tx_log PRIMARY KEY,
    product_id       NUMBER        NOT NULL,
    user_id          NUMBER        NOT NULL,
    location_id      NUMBER,
    transaction_type VARCHAR2(20)  NOT NULL,
    quantity         NUMBER        NOT NULL,
    tx_timestamp     TIMESTAMP     DEFAULT SYSTIMESTAMP NOT NULL,
    notes            VARCHAR2(255),
    CONSTRAINT fk_tx_product
        FOREIGN KEY (product_id) REFERENCES product(product_id),
    CONSTRAINT fk_tx_user
        FOREIGN KEY (user_id) REFERENCES app_user(user_id),
    CONSTRAINT fk_tx_location
        FOREIGN KEY (location_id) REFERENCES location(location_id),
    CONSTRAINT ck_tx_quantity CHECK (quantity <> 0),
    CONSTRAINT ck_tx_type CHECK (transaction_type IN ('SALE','RESTOCK','ADJUST'))
);

------------------------------------------------------------
-- INDEXES (for performance on FK columns)
------------------------------------------------------------
CREATE INDEX idx_product_category ON product(category_id);
CREATE INDEX idx_product_vendor   ON product(vendor_id);
CREATE INDEX idx_stock_prod       ON stock_level(product_id);
CREATE INDEX idx_stock_loc        ON stock_level(location_id);
CREATE INDEX idx_poi_order        ON purchase_order_item(order_id);
CREATE INDEX idx_tx_prod          ON transaction_log(product_id);
CREATE INDEX idx_tx_user          ON transaction_log(user_id);
CREATE INDEX idx_tx_loc           ON transaction_log(location_id);



INSERT INTO app_user (user_id, first_name, last_name, role, email, phone, status)
VALUES (1, 'Aime',      'Tuyishime', 'ADMIN',      'aime.admin@adaptiverestock.rw',  '+250788000001', 'ACTIVE');
INSERT INTO app_user (user_id, first_name, last_name, role, email, phone, status)
VALUES (2, 'Honette',   'Uwase',     'MANAGER',    'honette.manager@adaptiverestock.rw', '+250788000002', 'ACTIVE');
INSERT INTO app_user (user_id, first_name, last_name, role, email, phone, status)
VALUES (3, 'William',   'Moria',     'STOCK_CLERK','william.stock@adaptiverestock.rw',   '+250788000003', 'ACTIVE');
INSERT INTO app_user (user_id, first_name, last_name, role, email, phone, status)
VALUES (4, 'Neza',      'Chance',    'CASHIER',    'neza.chance@adaptiverestock.rw',     '+250788000004', 'ACTIVE');
INSERT INTO app_user (user_id, first_name, last_name, role, email, phone, status)
VALUES (5, 'Elsa',      'Iradukunda','MANAGER',   'elsa.iradukunda@adaptiverestock.rw', '+250788000005', 'ACTIVE');
INSERT INTO app_user (user_id, first_name, last_name, role, email, phone, status)
VALUES (6, 'John',      'Kagabo',    'CASHIER',   'john.kagabo@adaptiverestock.rw',     '+250788000006', 'ACTIVE');
INSERT INTO app_user (user_id, first_name, last_name, role, email, phone, status)
VALUES (7, 'Grace',     'Mukamana',  'STOCK_CLERK','grace.mukamana@adaptiverestock.rw', '+250788000007', 'ACTIVE');
INSERT INTO app_user (user_id, first_name, last_name, role, email, phone, status)
VALUES (8, 'Eric',      'Niyonsenga','ACCOUNTANT','eric.niyonsenga@adaptiverestock.rw', '+250788000008', 'ACTIVE');
INSERT INTO app_user (user_id, first_name, last_name, role, email, phone, status)
VALUES (9, 'Alice',     'Uwimana',   'CASHIER',   'alice.uwimana@adaptiverestock.rw',   '+250788000009', 'INACTIVE');
INSERT INTO app_user (user_id, first_name, last_name, role, email, phone, status)
VALUES (10,'Patrick',   'Habyarimana','MANAGER',  'patrick.habyarimana@adaptiverestock.rw', '+250788000010', 'ACTIVE');
--Querys
SELECT * FROM product FETCH FIRST 10 ROWS ONLY;
SELECT * FROM stock_level FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vendor FETCH FIRST 10 ROWS ONLY;
SELECT * FROM category FETCH FIRST 10 ROWS ONLY;
SELECT * FROM transaction_log FETCH FIRST 10 ROWS ONLY;

--Actual usecase
SELECT transaction_type,
       COUNT(*) AS num_sales
FROM transaction_log
WHERE transaction_type = 'SALE'

--FK_TEST
INSERT INTO product (product_id, name, category_id, vendor_id, unit, reorder_point, unit_cost)
VALUES (777, 'Test Product OK', 1, 1, 'pcs', 10, 500);

--join(inner)
SELECT p.product_id,
       p.name AS product_name,
       c.category_name,
       v.vendor_name,
       p.unit_cost
FROM product p
JOIN category c ON p.category_id = c.category_id
JOIN vendor v ON p.vendor_id = v.vendor_id
ORDER BY p.product_id;


--grouped by
SELECT p.product_id,
       p.name AS product,
       SUM(s.quantity) AS total_stock
FROM product p
JOIN stock_level s ON p.product_id = s.product_id
GROUP BY p.product_id, p.name
ORDER BY total_stock DESC;



GROUP BY transaction_type;

-- constraint
INSERT INTO product (product_id, name, category_id, vendor_id, unit_cost)
VALUES (999, NULL, 1, 1, 500);





