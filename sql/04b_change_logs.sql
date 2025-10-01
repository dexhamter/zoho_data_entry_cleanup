-- =============================================================
-- 04b_change_log.sql
-- Purpose: Record every change made in the raw table
-- =============================================================

-- ====================
-- CUSTOMERS CHANGE LOG
-- ====================
DROP TABLE IF EXISTS zoho_clean.change_log_customers;

CREATE TABLE zoho_clean.change_log_customers AS
SELECT
	raw.customer_id AS old_customer_id,
	map.new_customer_id,

	-- any_change flag
	CASE WHEN
		(raw.first_name IS DISTINCT FROM clean.first_name)
		OR (raw.last_name IS DISTINCT FROM clean.last_name)
		OR (raw.company IS DISTINCT FROM clean.company)
		OR (raw.billing_address IS DISTINCT FROM clean.billing_address)
		OR (raw.gstin IS DISTINCT FROM clean.gstin)
	THEN 1 ELSE 0 END AS any_change,

	-- change_type
	CASE
		WHEN map.new_customer_id IS NULL THEN 'dropped'
		WHEN raw.customer_id = map.new_customer_id AND
			NOT (
				(raw.first_name IS DISTINCT FROM clean.first_name)
				OR (raw.last_name IS DISTINCT FROM clean.last_name)
				OR (raw.company IS DISTINCT FROM clean.company)
				OR (raw.billing_address IS DISTINCT FROM clean.billing_address)
				OR (raw.gstin IS DISTINCT FROM clean.gstin)
			) THEN 'unchanged'
		WHEN raw.customer_id = map.new_customer_id AND (
			(raw.first_name IS DISTINCT FROM clean.first_name)
			OR (raw.last_name IS DISTINCT FROM clean.last_name)
			OR (raw.company IS DISTINCT FROM clean.company)
			OR (raw.billing_address IS DISTINCT FROM clean.billing_address)
			OR (raw.gstin IS DISTINCT FROM clean.gstin)
		) THEN 'updated'
		ELSE 'merged'
	END AS change_type,

	-- field-level diffs
	CASE WHEN raw.first_name IS DISTINCT FROM clean.first_name OR raw.last_name IS DISTINCT FROM clean.last_name
		THEN CONCAT(
			'Name changed: ',
			COALESCE(raw.first_name || ' ' || raw.last_name, '[NULL]'),
			' → ',
			COALESCE(clean.first_name || ' ' || clean.last_name, '[NULL]')
		)
	END AS name_change,

	CASE WHEN raw.company IS DISTINCT FROM clean.company
		THEN CONCAT(
			'Company changed: ',
			COALESCE(raw.company, '[NULL]'),
			' → ',
			COALESCE(clean.company, '[NULL]')
		)
	END AS company_change,

	CASE WHEN raw.billing_address IS DISTINCT FROM clean.billing_address
		THEN CONCAT(
			'Address changed: ',
			COALESCE(raw.billing_address, '[NULL]'),
			' → ',
			COALESCE(clean.billing_address, '[NULL]')
		)
	END AS address_change,

	CASE WHEN raw.gstin IS DISTINCT FROM clean.gstin
		THEN CONCAT(
			'GSTIN changed: ',
			COALESCE(raw.gstin, '[NULL]'),
			' → ',
			COALESCE(clean.gstin, '[NULL]')
		)
	END AS gstin_change

FROM zoho_raw.customers_raw raw
LEFT JOIN zoho_clean.customer_id_mapping map
	ON raw.customer_id = map.old_customer_id
LEFT JOIN zoho_clean.customers clean
	ON map.new_customer_id = clean.customer_id
	
ORDER BY change_type, old_customer_id;

-- ===================
-- PRODUCTS CHANGE LOG
-- ===================
DROP TABLE IF EXISTS zoho_clean.change_log_products;

CREATE TABLE zoho_clean.change_log_products AS
SELECT
	raw.sku AS old_sku,
	clean.sku AS new_sku,

	-- combined any-change flag
	CASE
		WHEN
			(raw.product_name IS DISTINCT FROM clean.product_name)
			OR (raw.category IS DISTINCT FROM clean.category)
			OR (raw.unit IS DISTINCT FROM clean.unit)
			OR (
				(NULLIF(REGEXP_REPLACE(raw.selling_price, '[^0-9.]', '', 'g'), '')::numeric)
				IS DISTINCT FROM
				clean.selling_price
			)
		THEN 1 ELSE 0
	END AS any_change,

	-- change_type: dropped / unchanged / updated / mapped
	CASE
		WHEN clean.sku IS NULL THEN 'dropped'
		WHEN raw.sku = clean.sku AND (
			NOT (
				(raw.product_name IS DISTINCT FROM clean.product_name)
				OR (raw.category IS DISTINCT FROM clean.category)
				OR (raw.unit IS DISTINCT FROM clean.unit)
				OR (
					(NULLIF(REGEXP_REPLACE(raw.selling_price, '[^0-9.]', '', 'g'), '')::numeric)
					IS DISTINCT FROM
					clean.selling_price
				)
			)
		) THEN 'unchanged'
		WHEN raw.sku = clean.sku AND (
			(raw.product_name IS DISTINCT FROM clean.product_name)
			OR (raw.category IS DISTINCT FROM clean.category)
			OR (raw.unit IS DISTINCT FROM clean.unit)
			OR (
				(NULLIF(REGEXP_REPLACE(raw.selling_price, '[^0-9.]', '', 'g'), '')::numeric)
				IS DISTINCT FROM
				clean.selling_price
			)
		) THEN 'updated'
		ELSE 'mapped'
	END AS change_type,

	CASE
		WHEN raw.product_name IS DISTINCT FROM clean.product_name
		THEN CONCAT(
			'Name changed; ',
			COALESCE(raw.product_name, '[NULL]'),
			' → ',
			COALESCE(clean.product_name, '[NULL]')
		)
	END AS name_change,

	CASE
		WHEN raw.category IS DISTINCT FROM clean.category
		THEN CONCAT(
			'Category changed: ',
			COALESCE(raw.category, '[NULL]'),
			' → ',
			COALESCE(clean.category, '[NULL]')
		)
	END AS category_change,

	CASE
		WHEN raw.unit IS DISTINCT FROM clean.unit
		THEN CONCAT(
			'Unit changed: ',
			COALESCE(raw.unit, '[NULL]'),
			' → ',
			COALESCE(clean.unit, '[NULL]')
		)
	END AS unit_change,

	CASE 
        WHEN raw.selling_price::text IS DISTINCT FROM clean.selling_price::text
        THEN CONCAT('Selling price changed: ', COALESCE(raw.selling_price::text,'[NULL]'),
                    ' → ', COALESCE(clean.selling_price::text,'[NULL]'))
    END AS selling_price_change

FROM zoho_raw.products_raw raw
LEFT JOIN zoho_clean.products clean
	ON raw.sku = clean.sku

ORDER BY change_type, old_sku;

-- =======================
-- SALES ORDERS CHANGE LOG
-- =======================
DROP TABLE IF EXISTS zoho_clean.change_log_sales_orders;

CREATE TABLE zoho_clean.change_log_sales_orders AS
SELECT
	raw.order_id AS old_order_id,
	clean.order_id AS new_order_id,

	CASE
		WHEN
			(
				(NULLIF(REGEXP_REPLACE(raw.total_amount::text, '[^0-9.-]', '', 'g'), '')::numeric)
				IS DISTINCT FROM
				clean.calculated_total
			)
			OR (LOWER(TRIM(raw.payment_status))
				IS DISTINCT FROM
				LOWER(TRIM(clean.payment_status_raw))
			)
			OR (raw.customer_id IS DISTINCT FROM clean.customer_id)
			OR (raw.product_sku IS DISTINCT FROM clean.product_sku)
			OR (raw.order_date::text IS DISTINCT FROM clean.order_date::text)
		THEN 1 ELSE 0
	END AS any_change,

	-- change_type
	CASE
		WHEN clean.order_id IS NULL THEN 'dropped'
		WHEN raw.order_id = clean.order_id AND (
			NOT (
					(
					(NULLIF(REGEXP_REPLACE(raw.total_amount::text, '[^0-9.-]', '', 'g'), '')::numeric)
					IS DISTINCT FROM
					clean.calculated_total
				)
				OR (
					LOWER(TRIM(raw.payment_status))
					IS DISTINCT FROM
					LOWER(TRIM(clean.payment_status_raw))
				)
				OR (raw.customer_id IS DISTINCT FROM clean.customer_id)
				OR (raw.product_sku IS DISTINCT FROM clean.product_sku)
				OR (raw.order_date::text IS DISTINCT FROM clean.order_date::text)
				)
		) THEN 'unchanged'
		WHEN raw.order_id = clean.order_id AND (
			(
				(NULLIF(REGEXP_REPLACE(raw.total_amount::text, '[^0-9.-]', '', 'g'), '')::numeric)
				IS DISTINCT FROM
				clean.calculated_total
			)
			OR (
				LOWER(TRIM(raw.payment_status))
				IS DISTINCT FROM
				LOWER(TRIM(clean.payment_status_raw))
			)
			OR (raw.customer_id IS DISTINCT FROM clean.customer_id)
			OR (raw.product_sku IS DISTINCT FROM clean.product_sku)
			OR (raw.order_date::text IS DISTINCT FROM clean.order_date::text)
		) THEN 'updated'
		ELSE 'transformed'
	END AS change_type,

	CASE WHEN
		raw.order_date::text IS DISTINCT FROM clean.order_date::text
		THEN CONCAT('Date standardized: ', COALESCE(raw.order_date::text, '[NULL]'),
			' → ', COALESCE(clean.order_date::text, '[NULL]'))
	END AS date_change,

	CASE
		WHEN raw.total_amount IS DISTINCT FROM clean.calculated_total::text
		THEN CONCAT('Total recalculated: ', COALESCE(raw.total_amount::text, '[NULL]'),
			' → ', COALESCE(clean.calculated_total::text, '[NULL]'))
	END AS total_change,

	CASE
		WHEN raw.payment_status IS DISTINCT FROM clean.payment_status_raw
		THEN CONCAT('Payment status changed: ', COALESCE(raw.payment_status, '[NULL]'),
			' → ', COALESCE(clean.payment_status_raw, '[NULL]'))
	END AS status_change,

	CASE
		WHEN raw.customer_id IS DISTINCT FROM clean.customer_id
		THEN CONCAT('Customer reassigned: ', COALESCE(raw.customer_id, '[NULL]'),
			' → ', COALESCE(clean.customer_id, '[NULL]'))
	END AS customer_change,

	CASE
		WHEN raw.product_sku IS DISTINCT FROM clean.product_sku
		THEN CONCAT('Product reassigned: ', COALESCE(raw.product_sku, '[NULL]'),
			' → ', COALESCE(clean.product_sku, '[NULL]'))
	END AS product_change

FROM zoho_raw.sales_orders_raw raw
LEFT JOIN zoho_clean.sales_orders clean
	ON raw.order_id = clean.order_id
	
ORDER BY change_type, old_order_id;

SELECT * FROM zoho_clean.change_log_products;

SELECT * FROM zoho_clean.change_log_sales_orders;