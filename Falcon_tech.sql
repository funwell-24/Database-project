-- Falcon Tech - Inventory & Repair Service Management System (MySQL)
-- Week 8 Assignment 
-- Author: Fabian Rono
-- Date: 29/08/2025
-- Purpose:
--   - Demonstrates a complete relational schema in MySQL
--   - Includes PK, FK, NOT NULL, UNIQUE, CHECK (MySQL 8+), 1-1, 1-M, M-M


-- 0) SAFETY: create & use a dedicated database (adjust if needed)

CREATE DATABASE IF NOT EXISTS falcon_tech
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE falcon_tech;

-- For MySQL 8+, CHECK constraints are enforced. 
-- You can also enable strict modes if you want:
-- SET sql_mode = 'STRICT_TRANS_TABLES,NO_ZERO_DATE,NO_ZERO_IN_DATE';


-- 1) REFERENCE 
-- 1.1) Staff users (techs, sales, admin)
CREATE TABLE users (
  user_id       BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  full_name     VARCHAR(100)               NOT NULL,
  email         VARCHAR(120)               NOT NULL UNIQUE,
  phone         VARCHAR(30)                UNIQUE,
  role          ENUM('admin','tech','sales') NOT NULL DEFAULT 'sales',
  created_at    TIMESTAMP                  NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 1.2) Customers (people who buy or bring devices for repair)
CREATE TABLE customers (
  customer_id   BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  full_name     VARCHAR(100)               NOT NULL,
  email         VARCHAR(120)               UNIQUE,
  phone         VARCHAR(30)                UNIQUE,
  created_at    TIMESTAMP                  NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 1.3) 1–1 example: customer_profile (exactly one profile row per customer)
CREATE TABLE customer_profile (
  customer_id   BIGINT UNSIGNED PRIMARY KEY,
  tax_id        VARCHAR(50)                UNIQUE,
  date_of_birth DATE,
  address_line1 VARCHAR(120),
  address_line2 VARCHAR(120),
  city          VARCHAR(80),
  country       VARCHAR(80),
  CONSTRAINT fk_customer_profile_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;
-- (1–1) Enforced by PK customer_id also being FK → customers(customer_id)

-- 1.4) Product categories
CREATE TABLE categories (
  category_id   BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  name          VARCHAR(80)                NOT NULL UNIQUE
) ENGINE=InnoDB;

-- 1.5) Products (computers, parts, accessories)
CREATE TABLE products (
  product_id    BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  sku           VARCHAR(64)                NOT NULL UNIQUE,
  name          VARCHAR(150)               NOT NULL,
  brand         VARCHAR(100),
  category_id   BIGINT UNSIGNED           NOT NULL,
  unit_price    DECIMAL(10,2)              NOT NULL DEFAULT 0.00,
  stock_qty     INT                        NOT NULL DEFAULT 0,
  active        TINYINT(1)                 NOT NULL DEFAULT 1,
  CONSTRAINT fk_products_category
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_products_price
    CHECK (unit_price >= 0),
  CONSTRAINT chk_products_stock
    CHECK (stock_qty >= 0)
) ENGINE=InnoDB;

-- 1.6) Suppliers (for purchasing stock/parts)
CREATE TABLE suppliers (
  supplier_id   BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  name          VARCHAR(150)               NOT NULL UNIQUE,
  email         VARCHAR(120),
  phone         VARCHAR(30),
  created_at    TIMESTAMP                  NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 1.7) M–M example: which supplier can supply which product
CREATE TABLE supplier_products (
  supplier_id   BIGINT UNSIGNED NOT NULL,
  product_id    BIGINT UNSIGNED NOT NULL,
  supplier_sku  VARCHAR(64),
  PRIMARY KEY (supplier_id, product_id),
  CONSTRAINT fk_sp_supplier
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_sp_product
    FOREIGN KEY (product_id)  REFERENCES products(product_id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;


-- 2) PURCHASING (STOCK IN)
-- 2.1) Purchase Orders (to suppliers)
CREATE TABLE purchase_orders (
  po_id         BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  supplier_id   BIGINT UNSIGNED           NOT NULL,
  ordered_at    DATETIME                  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  status        ENUM('draft','placed','received','cancelled') NOT NULL DEFAULT 'draft',
  notes         TEXT,
  CONSTRAINT fk_po_supplier
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 2.2) Purchase Order Items (M–M: products within a PO)
CREATE TABLE purchase_order_items (
  po_id         BIGINT UNSIGNED           NOT NULL,
  product_id    BIGINT UNSIGNED           NOT NULL,
  qty           INT                        NOT NULL,
  unit_cost     DECIMAL(10,2)              NOT NULL,
  PRIMARY KEY (po_id, product_id),
  CONSTRAINT fk_poi_po
    FOREIGN KEY (po_id)      REFERENCES purchase_orders(po_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_poi_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_poi_qty
    CHECK (qty > 0),
  CONSTRAINT chk_poi_cost
    CHECK (unit_cost >= 0)
) ENGINE=InnoDB;


-- 3) SALES (STOCK OUT)
-- 3.1) Sales Orders
CREATE TABLE sales_orders (
  order_id      BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  customer_id   BIGINT UNSIGNED           NOT NULL,
  order_date    DATETIME                  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  status        ENUM('pending','paid','shipped','cancelled','refunded') NOT NULL DEFAULT 'pending',
  created_by    BIGINT UNSIGNED, -- user_id who created the order
  CONSTRAINT fk_so_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_so_user
    FOREIGN KEY (created_by)  REFERENCES users(user_id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 3.2) Sales Order Items (M–M: products in an order)
CREATE TABLE sales_order_items (
  order_id      BIGINT UNSIGNED           NOT NULL,
  product_id    BIGINT UNSIGNED           NOT NULL,
  qty           INT                        NOT NULL,
  unit_price    DECIMAL(10,2)              NOT NULL,
  discount_pct  DECIMAL(5,2)               NOT NULL DEFAULT 0.00,
  PRIMARY KEY (order_id, product_id),
  CONSTRAINT fk_soi_order
    FOREIGN KEY (order_id)  REFERENCES sales_orders(order_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_soi_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_soi_qty
    CHECK (qty > 0),
  CONSTRAINT chk_soi_price
    CHECK (unit_price >= 0),
  CONSTRAINT chk_soi_discount
    CHECK (discount_pct >= 0 AND discount_pct <= 100)
) ENGINE=InnoDB;

-- 3.3) Payments (1–M: order → payments)
CREATE TABLE payments (
  payment_id    BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  order_id      BIGINT UNSIGNED           NOT NULL,
  amount        DECIMAL(10,2)              NOT NULL,
  method        ENUM('cash','mpesa','card','bank') NOT NULL,
  paid_at       DATETIME                   NOT NULL DEFAULT CURRENT_TIMESTAMP,
  received_by   BIGINT UNSIGNED, -- user_id
  CONSTRAINT fk_pay_order
    FOREIGN KEY (order_id)    REFERENCES sales_orders(order_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_pay_user
    FOREIGN KEY (received_by) REFERENCES users(user_id)
    ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT chk_pay_amount
    CHECK (amount > 0)
) ENGINE=InnoDB;

-- 3.4) Warranty (1–1: each sold item can have one warranty card)
CREATE TABLE warranties (
  warranty_id   BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  order_id      BIGINT UNSIGNED           NOT NULL,
  product_id    BIGINT UNSIGNED           NOT NULL,
  warranty_months INT                      NOT NULL DEFAULT 12,
  issued_on     DATE                       NOT NULL DEFAULT (CURRENT_DATE),
  expires_on    DATE                       GENERATED ALWAYS AS (DATE_ADD(issued_on, INTERVAL warranty_months MONTH)) STORED,
  UNIQUE KEY uk_warranty_item (order_id, product_id), -- (1–1) on a sold line
  CONSTRAINT fk_war_order
    FOREIGN KEY (order_id)  REFERENCES sales_orders(order_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_war_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_war_months
    CHECK (warranty_months >= 0)
) ENGINE=InnoDB;


-- 4) REPAIR WORKFLOWS
-- 4.1) Repair tickets (devices brought in for service)
CREATE TABLE repairs (
  repair_id     BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  customer_id   BIGINT UNSIGNED           NOT NULL,
  device_type   VARCHAR(80)               NOT NULL, -- e.g., Laptop, Desktop, Phone
  brand         VARCHAR(100),
  model         VARCHAR(100),
  serial_no     VARCHAR(120),
  problem_description TEXT                NOT NULL,
  status        ENUM('received','diagnosing','waiting_parts','in_progress','ready_for_pickup','completed','cancelled')
                 NOT NULL DEFAULT 'received',
  assigned_to   BIGINT UNSIGNED, -- user_id (tech)
  intake_date   DATETIME                  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  completed_date DATETIME,
  quoted_price  DECIMAL(10,2)             NOT NULL DEFAULT 0.00,
  final_price   DECIMAL(10,2),
  CONSTRAINT fk_rep_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_rep_tech
    FOREIGN KEY (assigned_to) REFERENCES users(user_id)
    ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT chk_rep_prices
    CHECK (quoted_price >= 0 AND (final_price IS NULL OR final_price >= 0))
) ENGINE=InnoDB;

-- 4.2) Repair parts used (M–M: repairs ↔ products)
CREATE TABLE repair_parts (
  repair_id     BIGINT UNSIGNED           NOT NULL,
  product_id    BIGINT UNSIGNED           NOT NULL,
  qty           INT                        NOT NULL,
  unit_price    DECIMAL(10,2)              NOT NULL,
  PRIMARY KEY (repair_id, product_id),
  CONSTRAINT fk_rp_repair
    FOREIGN KEY (repair_id) REFERENCES repairs(repair_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_rp_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_rp_qty
    CHECK (qty > 0),
  CONSTRAINT chk_rp_price
    CHECK (unit_price >= 0)
) ENGINE=InnoDB;

-- 4.3) Repair notes (1–M: repair → notes)
CREATE TABLE repair_notes (
  note_id       BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  repair_id     BIGINT UNSIGNED           NOT NULL,
  author_id     BIGINT UNSIGNED, -- user_id
  note_text     TEXT                       NOT NULL,
  created_at    DATETIME                   NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_rn_repair
    FOREIGN KEY (repair_id) REFERENCES repairs(repair_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_rn_author
    FOREIGN KEY (author_id) REFERENCES users(user_id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;


-- 5) INDEXES (beyond PK/UK) FOR PERFORMANCE

CREATE INDEX idx_products_category   ON products(category_id);
CREATE INDEX idx_products_active     ON products(active, stock_qty);
CREATE INDEX idx_sales_orders_customer ON sales_orders(customer_id, status, order_date);
CREATE INDEX idx_payments_order      ON payments(order_id, paid_at);
CREATE INDEX idx_repairs_customer    ON repairs(customer_id, status, intake_date);


-- RELATIONSHIP SUMMARY
-- - 1–1: customers ↔ customer_profile (same PK + FK)
-- - 1–M: customers → sales_orders, sales_orders → payments, repairs → repair_notes
-- - M–M: products ↔ sales_orders (via sales_order_items)
--         products ↔ suppliers (via supplier_products)
--         products ↔ repairs   (via repair_parts)

