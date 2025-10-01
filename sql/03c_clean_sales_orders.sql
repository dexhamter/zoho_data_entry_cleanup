-- =============================================================
-- 03c_clean_sales_orders.sql
-- Purpose: Clean and normalize data from sales orders table
-- =============================================================

-- 1. Create a mapping table for dropped customer_ids -> surviving clean customer_id
DROP TABLE IF EXISTS zoho_clean.customer_id_mapping;
CREATE TABLE zoho_clean.customer_id_mapping AS
SELECT DISTINCT ON (raw.customer_id)
	raw.customer_id AS old_customer_id,
	clean.customer_id AS new_customer_id
FROM zoho_raw.customers_raw raw
JOIN zoho_clean.customers clean
	ON raw.email = clean.email
ORDER BY raw.customer_id,
		(raw.phone = clean.phone) DESC;

DROP TABLE IF EXISTS zoho_clean.sales_orders;

CREATE TABLE zoho_clean.sales_orders AS
WITH cleaned AS (
	SELECT
		so.order_id,

		-- Map customer_id (fallback to original if no match in mapping)
		COALESCE(map.new_customer_id, so.customer_id) AS customer_id,

		-- Keep product_sku for now, we'll join/flag later
		so.product_sku,
		CASE
			WHEN p.sku IS NULL THEN TRUE ELSE FALSE
		END AS is_invalid_sku,

		-- Normalize order_date to YYYY-MM-DD
		CASE
			-- dd/mm/yyyy
			WHEN so.order_date ~ '^\d{2}/\d{2}/\d{4}$'
				THEN TO_DATE(so.order_date, 'DD/MM/YYYY')

			-- yyyy/mm/dd
			WHEN so.order_date ~ '^\d{4}/\d{2}/\d{2}$'
				THEN TO_DATE(so.order_date, 'YYYY/MM/DD')

			-- dd-mm-yyyy
			WHEN so.order_date ~ '^\d{2}-\d{2}-\d{4}$'
				AND SUBSTRING(so.order_date, 1, 2)::INT > 12
				THEN TO_DATE(so.order_date, 'DD/MM/YYYY')

			-- mm-dd-yyyy
			WHEN so.order_date ~ '^\d{2}-\d{2}-\d{4}$'
				AND SUBSTRING(so.order_date, 1, 2)::INT <= 12
				THEN TO_DATE(so.order_date, 'MM/DD/YYYY')

			-- yyyy-mm-dd
			WHEN so.order_date ~ '^\d{4}-\d{2}-\d{2}$'
				THEN TO_DATE(so.order_date, 'YYYY/MM/DD')
		END AS order_date,

		-- Numeric cleanup
		CAST(so.quantity AS NUMERIC) AS quantity,
		CAST(so.unit_price AS NUMERIC) AS unit_price,
		CAST(so.total_amount AS NUMERIC) AS total_amount,

		-- calculate total
		ROUND(CAST(so.quantity AS NUMERIC) * CAST(so.unit_price AS NUMERIC), 2) AS calculated_total,

		-- Standardize payment status
		INITCAP(LOWER(so.payment_status)) AS payment_status_raw,

		-- Flags
		CASE WHEN CAST(so.quantity AS NUMERIC) < 0 THEN TRUE ELSE FALSE END AS is_negative_qty,
		CASE WHEN CAST(so.quantity AS NUMERIC) = 0 THEN TRUE ELSE FALSE END AS is_zero_qty,
		CASE WHEN ROUND(CAST(so.quantity AS NUMERIC) * CAST(so.unit_price AS NUMERIC), 2) <> ROUND(CAST(so.total_amount AS NUMERIC), 2)
			THEN TRUE ELSE FALSE END AS is_total_mismatch
	FROM zoho_raw.sales_orders_raw so
	LEFT JOIN zoho_clean.customer_id_mapping map
		ON so.customer_id = map.old_customer_id
	LEFT JOIN zoho_clean.products p
		ON so.product_sku = p.sku
)
SELECT * FROM cleaned;

-- QA checks

-- 1. Check distribution of customer_id mapping
SELECT customer_id, COUNT(*) AS order_count
FROM zoho_clean.sales_orders
GROUP BY customer_id
ORDER BY order_count DESC;

-- 2. Count valid vs invalid SKUs
SELECT is_invalid_sku, COUNT(*) AS order_count
FROM zoho_clean.sales_orders
GROUP BY is_invalid_sku;

-- 3. Inspect distinct payment statuses after normalization
SELECT DISTINCT payment_status_raw
FROM zoho_clean.sales_orders;

-- 4. Check total consistency: how many mismatches?
SELECT is_total_mismatch, COUNT(*) AS order_count
FROM zoho_clean.sales_orders
GROUP BY is_total_mismatch;

SELECT * FROM zoho_clean.customer_id_mapping;