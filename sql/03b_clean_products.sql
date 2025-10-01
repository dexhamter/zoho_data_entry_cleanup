-- ==========================================================
-- 03b_clean_products.sql
-- Purpose: Clean and normalize data from raw products table.
-- ==========================================================

-- 1. Create clean schema if not exists
CREATE SCHEMA IF NOT EXISTS zoho_clean;

-- 2. Drop table if re-running script
DROP TABLE IF EXISTS zoho_clean.products;

-- 3. Create cleaned products table
CREATE TABLE zoho_clean.products AS
WITH base AS (
	SELECT
		sku,
		-- 1. Product name: keep as-is for now, will handle missing later
		product_name,

		-- 2. Normalize categories
		CASE
			WHEN LOWER(TRIM(category)) IN ('accesories', 'accessories') THEN 'Accessories'
			WHEN LOWER(TRIM(category)) IN ('lens', 'lenses') THEN 'Lenses'
			WHEN LOWER(TRIM(category)) IN ('sunglasses', 'sunglases', 'sunglass') THEN 'Sunglasses'
			ELSE INITCAP(category) -- fallback: capitalize first letter
		END AS category,

		-- 3. Description: keep as-is
		description,

		-- 4. Units: normalize
		CASE
			WHEN LOWER(TRIM(unit)) IN ('nos', 'piece', 'pcs') THEN 'pcs'
			ELSE unit
		END AS unit,

		-- 5. Selling price: remove currency symbols and cast to numeric
		CAST(REGEXP_REPLACE(selling_price, '[^0-9.]', '', 'g') AS NUMERIC) AS selling_price,

		-- 6. Cost price: remove currency symbols and cast to numeric
		CAST(REGEXP_REPLACE(cost_price, '[^0-9.]', '', 'g') AS NUMERIC) AS cost_price,

		-- 7. Stock values
		CAST(opening_stock AS INTEGER) AS opening_stock,
		CAST(reorder_level AS INTEGER) AS reorder_level,

		-- 8. Tax
		tax
	FROM zoho_raw.products_raw
),
flagged AS (
	SELECT *,
		-- Flag missing product names
		CASE
			WHEN product_name IS NULL OR TRIM(product_name) = ''
				THEN FALSE ELSE TRUE END AS has_name
	FROM base
),

-- Deduplicate by SKU
ranked AS (
	SELECT *,
		ROW_NUMBER() OVER (
			PARTITION BY sku
			ORDER BY has_name DESC -- prefer rows with a product name		
		) AS rn
	FROM flagged
)

-- Keep only the best row per SKU
SELECT *
FROM ranked
WHERE rn = 1;

-- Data Validation

-- 1. Row Counts
SELECT COUNT(*) FROM zoho_clean.products;

-- 2. Categories check
SELECT DISTINCT category
FROM zoho_clean.products;

-- 3. Unit check
SELECT DISTINCT unit
FROM zoho_clean.products;

-- 4. Duplicates by SKU
SELECT sku, COUNT(*)
FROM zoho_clean.products
GROUP BY sku
HAVING COUNT(*) > 1;

-- 5. Numeric prices check
SELECT COUNT(*)
FROM zoho_clean.products
WHERE selling_price IS NULL OR selling_price <= 0;

SELECT COUNT(*)
FROM zoho_clean.products
WHERE cost_price IS NULL OR cost_price <= 0;

-- 6. Missing product names
SELECT COUNT(*)
FROM zoho_clean.products
WHERE has_name = FALSE;

SELECT *
FROM zoho_clean.products
LIMIT 10;