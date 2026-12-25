-- =====================================================================
-- E-commerce database schema (PostgreSQL 14+)
-- 15 tables: customers, customer_addresses, categories, suppliers,
-- products, inventory, carts, cart_items, orders, order_items, payments,
-- shipments, reviews, coupons, order_coupons
--
-- Run: psql -d shop -f schema.sql
-- =====================================================================

BEGIN;

DROP TABLE IF EXISTS order_coupons, reviews, shipments, payments, order_items,
    orders, cart_items, carts, inventory, products, suppliers, categories,
    customer_addresses, customers, coupons CASCADE;

-- ---------------------------------------------------------------- customers
CREATE TABLE customers (
    customer_id   BIGSERIAL PRIMARY KEY,
    email         VARCHAR(160) NOT NULL UNIQUE,
    full_name     VARCHAR(120) NOT NULL,
    phone         VARCHAR(30),
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    is_active     BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT customers_email_format
        CHECK (email ~* '^[^@[:space:]]+@[^@[:space:]]+\.[a-z]{2,}$')
);

CREATE INDEX idx_customers_created_at ON customers (created_at);

-- -------------------------------------------------------- customer_addresses
CREATE TABLE customer_addresses (
    address_id    BIGSERIAL PRIMARY KEY,
    customer_id   BIGINT NOT NULL REFERENCES customers (customer_id) ON DELETE CASCADE,
    label         VARCHAR(40) NOT NULL DEFAULT 'home',
    line1         VARCHAR(160) NOT NULL,
    line2         VARCHAR(160),
    city          VARCHAR(80) NOT NULL,
    governorate   VARCHAR(80) NOT NULL,
    postal_code   VARCHAR(20),
    country       CHAR(2) NOT NULL DEFAULT 'EG',
    is_default    BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE INDEX idx_addresses_customer ON customer_addresses (customer_id);
-- At most one default address per customer.
CREATE UNIQUE INDEX uq_default_address ON customer_addresses (customer_id)
    WHERE is_default;

-- --------------------------------------------------------------- categories
CREATE TABLE categories (
    category_id   SERIAL PRIMARY KEY,
    name          VARCHAR(80) NOT NULL UNIQUE,
    parent_id     INT REFERENCES categories (category_id) ON DELETE SET NULL,
    CONSTRAINT categories_no_self_parent
        CHECK (parent_id IS NULL OR parent_id <> category_id)
);

-- ---------------------------------------------------------------- suppliers
CREATE TABLE suppliers (
    supplier_id    SERIAL PRIMARY KEY,
    name           VARCHAR(120) NOT NULL,
    contact_email  VARCHAR(160),
    country        CHAR(2),
    lead_time_days SMALLINT CHECK (lead_time_days >= 0)
);

-- ----------------------------------------------------------------- products
CREATE TABLE products (
    product_id    BIGSERIAL PRIMARY KEY,
    sku           VARCHAR(40) NOT NULL UNIQUE,
    name          VARCHAR(160) NOT NULL,
    category_id   INT NOT NULL REFERENCES categories (category_id),
    supplier_id   INT REFERENCES suppliers (supplier_id) ON DELETE SET NULL,
    unit_price    NUMERIC(12, 2) NOT NULL CHECK (unit_price >= 0),
    currency      CHAR(3) NOT NULL DEFAULT 'EGP',
    is_active     BOOLEAN NOT NULL DEFAULT TRUE,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_products_category ON products (category_id);
CREATE INDEX idx_products_active_price ON products (is_active, unit_price);

-- ---------------------------------------------------------------- inventory
CREATE TABLE inventory (
    product_id    BIGINT PRIMARY KEY REFERENCES products (product_id) ON DELETE CASCADE,
    quantity      INT NOT NULL DEFAULT 0 CHECK (quantity >= 0),
    reserved      INT NOT NULL DEFAULT 0 CHECK (reserved >= 0),
    reorder_level INT NOT NULL DEFAULT 5 CHECK (reorder_level >= 0),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT inventory_reserved_le_quantity CHECK (reserved <= quantity)
);

-- -------------------------------------------------------------------- carts
CREATE TABLE carts (
    cart_id       BIGSERIAL PRIMARY KEY,
    customer_id   BIGINT NOT NULL REFERENCES customers (customer_id) ON DELETE CASCADE,
    status        VARCHAR(12) NOT NULL DEFAULT 'open'
                  CHECK (status IN ('open', 'ordered', 'abandoned')),
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_carts_customer_status ON carts (customer_id, status);

-- --------------------------------------------------------------- cart_items
CREATE TABLE cart_items (
    cart_id       BIGINT NOT NULL REFERENCES carts (cart_id) ON DELETE CASCADE,
    product_id    BIGINT NOT NULL REFERENCES products (product_id),
    quantity      INT NOT NULL CHECK (quantity > 0),
    added_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (cart_id, product_id)
);

-- ------------------------------------------------------------------- orders
CREATE TABLE orders (
    order_id      BIGSERIAL PRIMARY KEY,
    customer_id   BIGINT NOT NULL REFERENCES customers (customer_id),
    address_id    BIGINT NOT NULL REFERENCES customer_addresses (address_id),
    status        VARCHAR(16) NOT NULL DEFAULT 'pending'
                  CHECK (status IN ('pending', 'paid', 'shipped', 'delivered',
                                    'cancelled', 'refunded')),
    subtotal      NUMERIC(12, 2) NOT NULL CHECK (subtotal >= 0),
    shipping_fee  NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (shipping_fee >= 0),
    discount      NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (discount >= 0),
    total         NUMERIC(12, 2) GENERATED ALWAYS AS (subtotal + shipping_fee - discount) STORED,
    placed_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT orders_total_non_negative
        CHECK (subtotal + shipping_fee - discount >= 0)
);

CREATE INDEX idx_orders_customer ON orders (customer_id, placed_at DESC);
CREATE INDEX idx_orders_status ON orders (status);

-- -------------------------------------------------------------- order_items
CREATE TABLE order_items (
    order_id      BIGINT NOT NULL REFERENCES orders (order_id) ON DELETE CASCADE,
    product_id    BIGINT NOT NULL REFERENCES products (product_id),
    quantity      INT NOT NULL CHECK (quantity > 0),
    unit_price    NUMERIC(12, 2) NOT NULL CHECK (unit_price >= 0),
    line_total    NUMERIC(12, 2) GENERATED ALWAYS AS (quantity * unit_price) STORED,
    PRIMARY KEY (order_id, product_id)
);

-- ----------------------------------------------------------------- payments
CREATE TABLE payments (
    payment_id      BIGSERIAL PRIMARY KEY,
    order_id        BIGINT NOT NULL REFERENCES orders (order_id) ON DELETE CASCADE,
    method          VARCHAR(20) NOT NULL
                    CHECK (method IN ('card', 'wallet', 'cash_on_delivery', 'bank_transfer')),
    amount          NUMERIC(12, 2) NOT NULL CHECK (amount > 0),
    status          VARCHAR(12) NOT NULL DEFAULT 'pending'
                    CHECK (status IN ('pending', 'captured', 'failed', 'refunded')),
    paid_at         TIMESTAMPTZ,
    transaction_ref VARCHAR(64) UNIQUE
);

CREATE INDEX idx_payments_order ON payments (order_id);

-- ---------------------------------------------------------------- shipments
CREATE TABLE shipments (
    shipment_id   BIGSERIAL PRIMARY KEY,
    order_id      BIGINT NOT NULL REFERENCES orders (order_id) ON DELETE CASCADE,
    carrier       VARCHAR(60) NOT NULL,
    tracking_code VARCHAR(60) UNIQUE,
    shipped_at    TIMESTAMPTZ,
    delivered_at  TIMESTAMPTZ,
    status        VARCHAR(16) NOT NULL DEFAULT 'preparing'
                  CHECK (status IN ('preparing', 'in_transit', 'delivered', 'returned')),
    CONSTRAINT shipments_dates_ordered
        CHECK (delivered_at IS NULL OR shipped_at IS NULL OR delivered_at >= shipped_at)
);

CREATE INDEX idx_shipments_status ON shipments (status);

-- ------------------------------------------------------------------ reviews
CREATE TABLE reviews (
    review_id     BIGSERIAL PRIMARY KEY,
    product_id    BIGINT NOT NULL REFERENCES products (product_id) ON DELETE CASCADE,
    customer_id   BIGINT NOT NULL REFERENCES customers (customer_id) ON DELETE CASCADE,
    rating        SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment       TEXT,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (product_id, customer_id)
);

CREATE INDEX idx_reviews_product ON reviews (product_id);

-- ------------------------------------------------------------------ coupons
CREATE TABLE coupons (
    coupon_id     SERIAL PRIMARY KEY,
    code          VARCHAR(24) NOT NULL UNIQUE,
    percent_off   SMALLINT CHECK (percent_off BETWEEN 1 AND 100),
    amount_off    NUMERIC(12, 2) CHECK (amount_off > 0),
    valid_from    DATE NOT NULL DEFAULT CURRENT_DATE,
    valid_until   DATE NOT NULL,
    max_uses      INT CHECK (max_uses > 0),
    CONSTRAINT coupons_one_kind CHECK (
        (percent_off IS NOT NULL AND amount_off IS NULL)
        OR (percent_off IS NULL AND amount_off IS NOT NULL)
    ),
    CONSTRAINT coupons_dates CHECK (valid_until >= valid_from)
);

-- ------------------------------------------------------------ order_coupons
CREATE TABLE order_coupons (
    order_id      BIGINT NOT NULL REFERENCES orders (order_id) ON DELETE CASCADE,
    coupon_id     INT NOT NULL REFERENCES coupons (coupon_id),
    applied_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (order_id, coupon_id)
);

COMMIT;
