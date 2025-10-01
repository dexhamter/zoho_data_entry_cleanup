-- =============================================================
-- 02c_explore_sales_orders.sql
-- Purpose: Explore and profile data from raw sales orders table
-- =============================================================

-- 1. Basic row count
SELECT COUNT(*) FROM zoho_raw.sales_orders_raw;

-- 2. Unique order ID check
SELECT order_id, COUNT(*)
FROM zoho_raw.sales_orders_raw
GROUP BY order_id
HAVING COUNT(*) > 1;

-- 3. Customer references
SELECT COUNT(*) AS total_orders,
	COUNT(DISTINCT customer_id) AS distinct_customers
FROM zoho_raw.sales_orders_raw;

-- Spot invalid/missing customer IDs
SELECT *
FROM zoho_raw.sales_orders_raw
WHERE customer_id IS NULL OR TRIM(customer_id) = '';

-- 4. Product references
SELECT COUNT(DISTINCT product_sku) AS distinct_products
FROM zoho_raw.sales_orders_raw;

-- Spot orders with missing/invalid SKU
SELECT *
FROM zoho_raw.sales_orders_raw
WHERE product_sku IS NULL OR TRIM(product_sku) = '';

-- 5. Order date formats
SELECT DISTINCT order_date
FROM zoho_raw.sales_orders_raw
LIMIT 10;

-- 6. Quantity sanity check
SELECT
	SUM(CASE WHEN CAST(quantity AS INTEGER) < 0 THEN 1 ELSE 0 END) AS negative_qty,
	SUM(CASE WHEN CAST(quantity AS INTEGER) = 0 THEN 1 ELSE 0 END) AS zero_qty
FROM zoho_raw.sales_orders_raw;

-- 7. Price / total_amount consistency
SELECT *
FROM zoho_raw.sales_orders_raw
WHERE ROUND(CAST(quantity AS NUMERIC) * CAST(unit_price AS NUMERIC), 2) <> ROUND(CAST(total_amount AS NUMERIC), 2);

-- 8. Payment status consistency
SELECT DISTINCT payment_status
FROM zoho_raw.sales_orders_raw;

-- Referential Integrity Checks

-- 1. Sales orders w/ customers not in cleaned customers
SELECT DISTINCT so.customer_id
FROM zoho_raw.sales_orders_raw so
LEFT JOIN zoho_clean.customers c
	ON so.customer_id = c.customer_id
WHERE c.customer_id IS NULL;

-- 2. Sales orders w/ products not in cleaned products
SELECT DISTINCT so.product_sku
FROM zoho_raw.sales_orders_raw so
LEFT JOIN zoho_clean.products p
	ON so.product_sku = p.sku
WHERE p.sku IS NULL;

SELECT r.customer_id, r.email, r.phone
FROM zoho_raw.customers_raw r
LEFT JOIN zoho_clean.customers c
  ON r.customer_id = c.customer_id
WHERE c.customer_id IS NULL;

SELECT *
FROM zoho_raw.customers_raw
WHERE email = 'priyanka.leroy@example.com';