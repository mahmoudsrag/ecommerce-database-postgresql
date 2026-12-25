-- =====================================================================
-- Sample data for the e-commerce schema.
-- Run after schema.sql:  psql -d shop -f seed.sql
-- =====================================================================

BEGIN;

TRUNCATE order_coupons, reviews, shipments, payments, order_items, orders,
         cart_items, carts, inventory, products, suppliers, categories,
         customer_addresses, customers, coupons RESTART IDENTITY CASCADE;

-- ------------------------------------------------------------------ customers
INSERT INTO customers (email, full_name, phone, created_at) VALUES
    ('m7hmoudsrag@gmail.com',      'Mahmoud Nabil',      '+201015693208', '2026-01-12'),
    ('sara.hassan@example.com',    'Sara Hassan',        '+201001112223', '2026-02-03'),
    ('omar.khaled@example.com',    'Omar Khaled',        '+201223334445', '2026-02-19'),
    ('nour.adel@example.com',      'Nour Adel',          '+201115556667', '2026-03-05'),
    ('youssef.tarek@example.com',  'Youssef Tarek',      '+201098887776', '2026-03-22'),
    ('mona.fathy@example.com',     'Mona Fathy',         '+201556667778', '2026-04-08'),
    ('ahmed.samir@example.com',    'Ahmed Samir',        '+201112223334', '2026-04-27'),
    ('heba.mostafa@example.com',   'Heba Mostafa',       '+201099998887', '2026-05-14'),
    ('karim.nabil@example.com',    'Karim Nabil',        '+201234445556', '2026-06-01'),
    ('dina.wael@example.com',      'Dina Wael',          '+201567778889', '2026-06-18');

-- -------------------------------------------------------- customer_addresses
INSERT INTO customer_addresses (customer_id, label, line1, city, governorate, postal_code, is_default) VALUES
    (1, 'home',   '12 El-Gomhoria St, Amiriya', 'Cairo',  'Cairo',      '11311', TRUE),
    (2, 'home',   '5 Makram Ebeid St',          'Cairo',  'Cairo',      '11471', TRUE),
    (2, 'work',   '18 El-Tahrir St, Dokki',     'Giza',   'Giza',       '12311', FALSE),
    (3, 'home',   '40 Ahmed Orabi St',          'Giza',   'Giza',       '12411', TRUE),
    (4, 'home',   '7 El-Nasr Rd',               'Cairo',  'Cairo',      '11528', TRUE),
    (5, 'home',   '23 Sphinx St',               'Giza',   'Giza',       '12556', TRUE),
    (6, 'home',   '9 Baghdad St, Korba',        'Cairo',  'Cairo',      '11341', TRUE),
    (7, 'home',   '3 El-Horreya St',            'Alexandria', 'Alexandria', '21519', TRUE),
    (8, 'home',   '61 Port Said St',            'Cairo',  'Cairo',      '11638', TRUE),
    (9, 'home',   '14 El-Salam Rd',             'Mansoura', 'Dakahlia', '35511', TRUE),
    (10, 'home',  '8 El-Bahr St',               'Cairo',  'Cairo',      '11321', TRUE);

-- --------------------------------------------------------------- categories
INSERT INTO categories (name, parent_id) VALUES
    ('Electronics', NULL),      -- 1
    ('Home & Kitchen', NULL),   -- 2
    ('Books', NULL),            -- 3
    ('Sports', NULL),           -- 4
    ('Laptops', 1);             -- 5 (child of Electronics)

-- ---------------------------------------------------------------- suppliers
INSERT INTO suppliers (name, contact_email, country, lead_time_days) VALUES
    ('Nile Distribution',  'orders@niledist.example.com', 'EG', 3),
    ('Cairo Tech Import',  'sales@cairotech.example.com', 'EG', 7),
    ('Levant Books Co.',   'hello@levantbooks.example.com', 'JO', 10),
    ('MedSport Trading',   'info@medsport.example.com',   'EG', 5);

-- ----------------------------------------------------------------- products
INSERT INTO products (sku, name, category_id, supplier_id, unit_price) VALUES
    ('SKU-1001', 'Wireless Mouse',                 1, 1,  450.00),
    ('SKU-1002', 'Mechanical Keyboard',            1, 1, 1850.00),
    ('SKU-1003', '27-inch IPS Monitor',            1, 2, 7200.00),
    ('SKU-1004', 'USB-C Hub 7-in-1',               1, 2,  980.00),
    ('SKU-1005', 'Noise-Cancelling Headphones',    1, 2, 3400.00),
    ('SKU-2001', 'Stainless Steel Cookware Set',   2, 1, 2600.00),
    ('SKU-2002', 'Electric Kettle 1.7L',           2, 1,  720.00),
    ('SKU-2003', 'Air Fryer 5L',                   2, 1, 3150.00),
    ('SKU-3001', 'Clean Code (Paperback)',         3, 3,  640.00),
    ('SKU-3002', 'Introduction to Algorithms',     3, 3, 1450.00),
    ('SKU-3003', 'Python Data Science Handbook',   3, 3,  780.00),
    ('SKU-4001', 'Yoga Mat 6mm',                   4, 4,  420.00),
    ('SKU-4002', 'Adjustable Dumbbell 20kg',       4, 4, 2100.00),
    ('SKU-4003', 'Running Shoes Size 42',          4, 4, 1750.00),
    ('SKU-5001', '14-inch Ultrabook (16GB/512GB)', 5, 2, 24500.00);

-- ---------------------------------------------------------------- inventory
INSERT INTO inventory (product_id, quantity, reserved, reorder_level) VALUES
    (1, 120, 4, 20), (2, 45, 2, 10), (3, 18, 1, 5), (4, 60, 0, 15),
    (5, 12, 2, 5),  (6, 25, 0, 5),  (7, 80, 3, 20), (8, 9, 1, 5),
    (9, 150, 0, 30),(10, 30, 1, 10), (11, 70, 0, 15),(12, 90, 2, 20),
    (13, 14, 0, 5), (14, 22, 1, 5), (15, 6, 1, 3);

-- -------------------------------------------------------------------- carts
INSERT INTO carts (customer_id, status, created_at) VALUES
    (1, 'ordered',   '2026-07-01'),
    (2, 'ordered',   '2026-07-03'),
    (3, 'open',      '2026-07-05'),
    (4, 'abandoned', '2026-07-06'),
    (5, 'ordered',   '2026-07-08'),
    (6, 'open',      '2026-07-09');

INSERT INTO cart_items (cart_id, product_id, quantity) VALUES
    (1, 1, 1), (1, 4, 1),
    (2, 10, 1), (2, 9, 2),
    (3, 5, 1),
    (4, 3, 1), (4, 2, 1),
    (5, 8, 1), (5, 7, 1),
    (6, 14, 1);

-- ------------------------------------------------------------------- orders
INSERT INTO orders (customer_id, address_id, status, subtotal, shipping_fee, discount, placed_at) VALUES
    (1, 1, 'delivered', 1430.00,  50.00, 0.00,  '2026-07-02 10:15+02'),
    (2, 2, 'delivered', 2730.00,  50.00, 100.00,'2026-07-04 14:40+02'),
    (5, 6, 'shipped',   3870.00,  75.00, 0.00,  '2026-07-09 09:05+02'),
    (7, 8, 'paid',      1850.00,  60.00, 0.00,  '2026-07-10 18:20+02'),
    (1, 1, 'paid',       780.00,  50.00, 0.00,  '2026-07-12 21:30+02'),
    (9, 10,'cancelled', 7200.00, 100.00, 0.00,  '2026-07-13 11:00+02'),
    (10, 11,'delivered', 420.00,  50.00, 0.00,  '2026-07-14 16:45+02'),
    (3, 4, 'pending',   1450.00,  50.00, 0.00,  '2026-07-15 08:10+02');

INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
    (1, 1, 1, 450.00), (1, 4, 1, 980.00),
    (2, 10, 1, 1450.00), (2, 9, 2, 640.00),
    (3, 8, 1, 3150.00), (3, 7, 1, 720.00),
    (4, 2, 1, 1850.00),
    (5, 11, 1, 780.00),
    (6, 3, 1, 7200.00),
    (7, 12, 1, 420.00),
    (8, 10, 1, 1450.00);

-- ----------------------------------------------------------------- payments
INSERT INTO payments (order_id, method, amount, status, paid_at, transaction_ref) VALUES
    (1, 'card',             1480.00, 'captured', '2026-07-02 10:17+02', 'TXN-100001'),
    (2, 'wallet',           2680.00, 'captured', '2026-07-04 14:42+02', 'TXN-100002'),
    (3, 'card',             3945.00, 'captured', '2026-07-09 09:07+02', 'TXN-100003'),
    (4, 'bank_transfer',    1910.00, 'captured', '2026-07-10 18:25+02', 'TXN-100004'),
    (5, 'cash_on_delivery',  830.00, 'pending',  NULL,                   NULL),
    (6, 'card',             7300.00, 'refunded', '2026-07-13 11:02+02', 'TXN-100006'),
    (7, 'card',              470.00, 'captured', '2026-07-14 16:47+02', 'TXN-100007'),
    (8, 'card',             1500.00, 'pending',  NULL,                   NULL);

-- ---------------------------------------------------------------- shipments
INSERT INTO shipments (order_id, carrier, tracking_code, shipped_at, delivered_at, status) VALUES
    (1, 'Aramex',      'ARX-88213', '2026-07-02 18:00+02', '2026-07-04 12:30+02', 'delivered'),
    (2, 'Bosta',       'BST-44190', '2026-07-05 09:00+02', '2026-07-07 15:10+02', 'delivered'),
    (3, 'Aramex',      'ARX-88455', '2026-07-09 20:00+02', NULL,                  'in_transit'),
    (7, 'Bosta',       'BST-44231', '2026-07-15 08:30+02', '2026-07-16 13:00+02', 'delivered'),
    (4, 'Mylerz',      NULL,        NULL,                  NULL,                  'preparing');

-- ------------------------------------------------------------------ reviews
INSERT INTO reviews (product_id, customer_id, rating, comment) VALUES
    (1, 1, 5, 'Comfortable and the battery lasts.'),
    (4, 1, 4, 'Works well, cable is a bit short.'),
    (10, 2, 5, 'The classic reference, worth the price.'),
    (9, 2, 4, 'Great content, print quality is average.'),
    (8, 5, 3, 'Good but the basket coating scratched early.'),
    (7, 5, 5, 'Boils fast and looks good on the counter.'),
    (2, 7, 4, 'Nice switches, a little loud.'),
    (11, 1, 5, 'Exactly what I needed for pandas and sklearn.'),
    (12, 10, 4, 'Good grip, slightly thin.'),
    (3, 9, 2, 'Arrived with a dead pixel, returned it.');

-- ------------------------------------------------------------------ coupons
INSERT INTO coupons (code, percent_off, amount_off, valid_from, valid_until, max_uses) VALUES
    ('WELCOME10',  10,   NULL, '2026-01-01', '2026-12-31', 1000),
    ('SUMMER250',  NULL, 250,  '2026-06-01', '2026-08-31', 300),
    ('BOOKS15',    15,   NULL, '2026-03-01', '2026-09-30', 200),
    ('EXPIRED5',    5,   NULL, '2026-01-01', '2026-02-01', 100);

INSERT INTO order_coupons (order_id, coupon_id) VALUES
    (2, 1),
    (5, 3);

COMMIT;
