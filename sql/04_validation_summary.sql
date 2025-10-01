-- ================================================================
-- 04_validation_summary.sql
-- Purpose: Generate a central validation summary for cleaned data
-- ================================================================

-- 1. Customers summary
SELECT
	COUNT(*) AS total_customers,
	SUM(CASE WHEN email IS NULL OR TRIM(email) = '' THEN 1 ELSE 0 END) AS missing_email,
	SUM(CASE WHEN is_valid_email THEN 1 ELSE 0 END) AS valid_email,
	SUM(CASE WHEN phone IS NULL OR TRIM(phone) = '' THEN 1 ELSE 0 END) AS missing_phone
FROM zoho_clean.customers;

-- 2. Products summary
SELECT
	COUNT(*) AS total_products,
	SUM(CASE WHEN has_name THEN 0 ELSE 1 END) AS missing_product_name,
	COUNT(DISTINCT category) AS distinct_categories,
	SUM(CASE WHEN unit NOT IN ('pcs') THEN 1 ELSE 0 END) AS non_standard_units,
	SUM(CASE WHEN selling_price IS NULL THEN 1 ELSE 0 END) AS missing_selling_price,
	SUM(CASE WHEN cost_price IS NULL THEN 1 ELSE 0 END) AS missing_cost_price
FROM zoho_clean.products;

--3. Sales Orders Summary
SELECT
	COUNT(*) AS total_orders,
	SUM(CASE WHEN is_zero_qty THEN 1 ELSE 0 END) AS zero_quantity_orders,
	SUM(CASE WHEN is_negative_qty THEN 1 ELSE 0 END) AS negative_quantity_orders,
	SUM(CASE WHEN is_invalid_sku THEN 1 ELSE 0 END) AS invalid_product_orders,
	SUM(CASE WHEN is_total_mismatch THEN 1 ELSE 0 END) AS total_mismatch_orders,
	COUNT(DISTINCT customer_id) AS distinct_customers_in_orders,
	COUNT(DISTINCT product_sku) AS distinct_products_in_orders
FROM zoho_clean.sales_orders;

-- 4. Referential Integrity checks
-- Customers in sales_orders_clean not in customers_clean
SELECT COUNT(DISTINCT so.customer_id) AS orphan_customers
FROM zoho_clean.sales_orders so
LEFT JOIN zoho_clean.customer_id_mapping map
	ON so.customer_id = map.old_customer_id
LEFT JOIN zoho_clean.customers c
	ON COALESCE(map.new_customer_id, so.customer_id) = c.customer_id
WHERE c.customer_id IS NULL;

-- Products in sales_orders_clean not in products_clean
SELECT COUNT(*) AS orphan_products
FROM zoho_clean.sales_orders so
LEFT JOIN zoho_clean.products p
	ON so.product_sku = p.sku
WHERE p.sku IS NULL;

-- 5. Quick Sanity / KPIs
-- Total revenue based on recalculated total
SELECT SUM(quantity * unit_price) AS total_revenue,
	AVG(quantity * unit_price) AS avg_order_value
FROM zoho_clean.sales_orders;

-- Top 5 products by quantity sold
SELECT so.product_sku,
	p.product_name,
	SUM(so.quantity) AS total_quantity
FROM zoho_clean.sales_orders so
LEFT JOIN zoho_clean.products p
	ON so.product_sku = p.sku
GROUP BY product_sku, product_name
ORDER BY total_quantity DESC
LIMIT 5;

-- Top 5 customers by spend
SELECT customer_id,
	SUM(quantity * unit_price) AS total_spend
FROM zoho_clean.sales_orders
GROUP BY customer_id
ORDER BY total_spend DESC
LIMIT 5;