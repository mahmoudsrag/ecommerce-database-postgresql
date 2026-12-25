-- =====================================================================
-- Reporting queries for the e-commerce schema.
-- Run any of them after schema.sql + seed.sql:
--   psql -d shop -f queries.sql
-- =====================================================================

-- 1. Revenue and order volume per month -------------------------------
SELECT date_trunc('month', placed_at)               AS month,
       count(*)                                     AS orders,
       sum(total)                                   AS revenue,
       round(avg(total), 2)                         AS avg_order_value
FROM orders
WHERE status NOT IN ('cancelled', 'refunded')
GROUP BY 1
ORDER BY 1;

-- 2. Top products by revenue ------------------------------------------
SELECT p.sku,
       p.name,
       sum(oi.quantity)                             AS units_sold,
       sum(oi.line_total)                           AS revenue
FROM order_items oi
JOIN orders o   ON o.order_id = oi.order_id AND o.status NOT IN ('cancelled', 'refunded')
JOIN products p ON p.product_id = oi.product_id
GROUP BY p.sku, p.name
ORDER BY revenue DESC
LIMIT 5;

-- 3. Customer lifetime value ------------------------------------------
SELECT c.customer_id,
       c.full_name,
       count(o.order_id)                            AS orders,
       coalesce(sum(o.total), 0)                    AS lifetime_value,
       max(o.placed_at)                             AS last_order_at
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
                  AND o.status NOT IN ('cancelled', 'refunded')
GROUP BY c.customer_id, c.full_name
ORDER BY lifetime_value DESC;

-- 4. Repeat customers (more than one paid order) ----------------------
SELECT c.full_name,
       count(*)                                     AS paid_orders
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.status IN ('paid', 'shipped', 'delivered')
GROUP BY c.full_name
HAVING count(*) > 1
ORDER BY paid_orders DESC;

-- 5. Abandoned carts and the value left behind ------------------------
SELECT ca.cart_id,
       c.full_name,
       ca.updated_at,
       count(ci.product_id)                         AS items,
       sum(ci.quantity * p.unit_price)              AS cart_value
FROM carts ca
JOIN customers c        ON c.customer_id = ca.customer_id
LEFT JOIN cart_items ci ON ci.cart_id = ca.cart_id
LEFT JOIN products p    ON p.product_id = ci.product_id
WHERE ca.status = 'abandoned'
GROUP BY ca.cart_id, c.full_name, ca.updated_at
ORDER BY cart_value DESC NULLS LAST;

-- 6. Stock below the reorder level ------------------------------------
SELECT p.sku,
       p.name,
       i.quantity,
       i.reserved,
       i.quantity - i.reserved                      AS available,
       i.reorder_level,
       s.name                                       AS supplier
FROM inventory i
JOIN products p       ON p.product_id = i.product_id
LEFT JOIN suppliers s ON s.supplier_id = p.supplier_id
WHERE i.quantity - i.reserved <= i.reorder_level
ORDER BY available ASC;

-- 7. Product rating summary -------------------------------------------
SELECT p.name,
       count(r.review_id)                           AS reviews,
       round(avg(r.rating), 2)                      AS avg_rating,
       count(*) FILTER (WHERE r.rating <= 2)        AS low_ratings
FROM products p
LEFT JOIN reviews r ON r.product_id = p.product_id
GROUP BY p.name
HAVING count(r.review_id) > 0
ORDER BY avg_rating DESC;

-- 8. Coupon usage ------------------------------------------------------
SELECT cp.code,
       cp.percent_off,
       cp.amount_off,
       count(oc.order_id)                           AS times_used,
       coalesce(sum(o.discount), 0)                 AS discount_given,
       cp.max_uses,
       (cp.valid_until < CURRENT_DATE)              AS expired
FROM coupons cp
LEFT JOIN order_coupons oc ON oc.coupon_id = cp.coupon_id
LEFT JOIN orders o         ON o.order_id = oc.order_id
GROUP BY cp.coupon_id, cp.code, cp.percent_off, cp.amount_off, cp.max_uses, cp.valid_until
ORDER BY times_used DESC;

-- 9. Payment method mix -------------------------------------------------
SELECT method,
       count(*)                                            AS payments,
       sum(amount)                                         AS total_amount,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1)  AS pct_of_payments
FROM payments
GROUP BY method
ORDER BY payments DESC;

-- 10. Average delivery time per carrier --------------------------------
SELECT carrier,
       count(*)                                                                  AS shipments,
       count(*) FILTER (WHERE status = 'delivered')                              AS delivered,
       round(avg(extract(epoch FROM (delivered_at - shipped_at)) / 86400.0), 1)  AS avg_days
FROM shipments
GROUP BY carrier
ORDER BY avg_days NULLS LAST;

-- 11. Category revenue share (child categories roll up to their root) --
WITH RECURSIVE category_tree AS (
    SELECT category_id, name, category_id AS root_id, name AS root_name
    FROM categories
    WHERE parent_id IS NULL
    UNION ALL
    SELECT c.category_id, c.name, t.root_id, t.root_name
    FROM categories c
    JOIN category_tree t ON t.category_id = c.parent_id
)
SELECT ct.root_name                                                      AS category,
       sum(oi.line_total)                                                AS revenue,
       round(100.0 * sum(oi.line_total)
             / nullif(sum(sum(oi.line_total)) OVER (), 0), 1)            AS pct_of_revenue
FROM order_items oi
JOIN orders o         ON o.order_id = oi.order_id
                     AND o.status NOT IN ('cancelled', 'refunded')
JOIN products p       ON p.product_id = oi.product_id
JOIN category_tree ct ON ct.category_id = p.category_id
GROUP BY ct.root_name
ORDER BY revenue DESC;

-- 12. Data-quality check: orders whose lines do not add up to the subtotal
SELECT o.order_id,
       o.subtotal,
       coalesce(sum(oi.line_total), 0)               AS lines_total
FROM orders o
LEFT JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY o.order_id, o.subtotal
HAVING o.subtotal <> coalesce(sum(oi.line_total), 0);
