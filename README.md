# E-commerce Database (PostgreSQL)

A normalized relational schema for an online store: 15 tables covering customers, catalog, inventory, carts, orders, payments, shipments, reviews and coupons. It ships with sample data and twelve reporting queries, including a recursive roll-up of revenue by category.

**Stack:** PostgreSQL 14+ · SQL (DDL, constraints, indexes, window functions, CTEs)

---

## What is in the repo

| File | Purpose |
|---|---|
| `schema.sql` | Creates the 15 tables with primary keys, foreign keys, `CHECK` constraints, generated columns and indexes |
| `seed.sql` | Inserts realistic sample data: 10 customers, 15 products, 8 orders, payments, shipments, reviews, coupons |
| `queries.sql` | 12 reporting queries: monthly revenue, top products, customer lifetime value, abandoned carts, low stock, coupon usage, delivery times, category share, and a data-quality check |

## Running it

```bash
createdb shop
psql -d shop -f schema.sql
psql -d shop -f seed.sql
psql -d shop -f queries.sql     # runs every report
```

## Schema

```mermaid
erDiagram
    customers ||--o{ customer_addresses : has
    customers ||--o{ carts : owns
    customers ||--o{ orders : places
    customers ||--o{ reviews : writes
    categories ||--o{ categories : parent_of
    categories ||--o{ products : classifies
    suppliers ||--o{ products : supplies
    products ||--|| inventory : stocked_in
    products ||--o{ cart_items : added_to
    products ||--o{ order_items : sold_as
    products ||--o{ reviews : reviewed_in
    carts ||--o{ cart_items : contains
    orders ||--o{ order_items : contains
    orders ||--o{ payments : paid_by
    orders ||--o{ shipments : shipped_by
    orders ||--o{ order_coupons : discounts
    coupons ||--o{ order_coupons : applied_to
    customer_addresses ||--o{ orders : ships_to
```

### Tables

**People and places**

- `customers` — account record: unique email, name, phone, signup date, active flag.
- `customer_addresses` — many addresses per customer, with a partial unique index that allows **at most one default address** per customer.

**Catalog**

- `categories` — self-referencing tree (`parent_id`), with a check that a category cannot be its own parent.
- `suppliers` — vendor name, contact and lead time.
- `products` — SKU, price, currency, category and optional supplier.
- `inventory` — one row per product: on-hand quantity, reserved quantity, reorder level, with checks that reserved never exceeds on-hand.

**Shopping and checkout**

- `carts` — one cart per shopping session, status `open` / `ordered` / `abandoned`.
- `cart_items` — composite primary key `(cart_id, product_id)`, quantity must be positive.
- `orders` — header with `subtotal`, `shipping_fee`, `discount` and a **generated** `total` column so the arithmetic can never drift from the components.
- `order_items` — line items with the price captured at purchase time (so later price changes do not rewrite history) and a generated `line_total`.
- `payments` — method, amount, status, optional capture time and unique transaction reference.
- `shipments` — carrier, tracking code, and a check that delivery cannot precede dispatch.

**Engagement and promotions**

- `reviews` — one review per customer per product (`UNIQUE (product_id, customer_id)`), rating constrained to 1–5.
- `coupons` — percentage **or** fixed-amount discount (enforced by a `CHECK`), validity window and optional usage cap.
- `order_coupons` — join table recording which coupon was applied to which order.

## Design decisions

- **Money as `NUMERIC(12,2)`, never `float`.** Rounding drift in totals is a real bug class.
- **Generated columns for `total` and `line_total`.** The database keeps the arithmetic consistent instead of trusting every client.
- **Historical prices on `order_items`.** Reporting on past revenue stays correct after a price change.
- **Constraints over application code.** `CHECK` and partial unique indexes stop the obvious bad states (negative quantity, two default addresses, a discount that is both a percentage and an amount) even when a buggy client writes directly.
- **Indexes that match the queries.** `orders (customer_id, placed_at DESC)` for order history, `products (is_active, unit_price)` for catalog browsing, plus the foreign-key indexes needed for joins.

## Reporting queries worth a look

- **Category revenue share** (`queries.sql` #11) uses a `RECURSIVE` CTE to roll child categories up to their root, then a window function for the percentage of total revenue.
- **Delivery performance** (#10) averages `delivered_at - shipped_at` per carrier and handles undelivered shipments with a `FILTER`.
- **Data-quality check** (#12) finds any order whose line items no longer match its header subtotal, which is the query you run after a migration.

## Possible extensions

- Partition `orders` and `order_items` by month once volume grows.
- Add a `stock_movements` table for a full inventory audit trail.
- Move `carts` to Redis for session-speed writes; keep the relational copy for analytics.

## License

MIT — see [LICENSE](LICENSE).
