-- =========================================================
-- 02b_explore_products.sql
-- Purpose: Explore and profile data from raw products table
-- =========================================================

-- 1. Count total rows
SELECT COUNT(*) AS total_rows
FROM zoho_raw.products_raw;

-- 2. Check for duplicate SKUs
SELECT sku, COUNT(*) AS cnt
FROM zoho_raw.products_raw
GROUP BY sku
HAVING COUNT(*) > 1;

-- 3. Check for duplicate product names
SELECT product_name, COUNT(*) AS cnt
FROM zoho_raw.products_raw
WHERE product_name IS NOT NULL AND TRIM(product_name) <> ''
GROUP BY product_name
HAVING COUNT(*) > 1;

-- 4. Missing product names
SELECT sku, product_name
FROM zoho_raw.products_raw
WHERE product_name IS NULL OR TRIM(product_name) = '';

-- 5. Inconsistent categories
SELECT DISTINCT category
FROM zoho_raw.products_raw
ORDER BY category;

-- 6. Inconsistent units
SELECT DISTINCT unit
FROM zoho_raw.products_raw
ORDER BY unit;

-- 7. Selling price formatting issues
SELECT sku, selling_price
FROM zoho_raw.products_raw
WHERE selling_price !~ '^[0-9.]+$';

-- 8. Cost price formatting issues
SELECT sku, cost_price
FROM zoho_raw.products_raw
WHERE cost_price !~ '^[0-9.]+$';

-- 9. Negative or zero stock values
SELECT sku, opening_stock, reorder_level
FROM zoho_raw.products_raw
WHERE CAST(opening_stock AS INTEGER) <= 0 OR CAST(reorder_level AS INTEGER) < 0;

-- 10. Tax values - distinct
SELECT DISTINCT tax
FROM zoho_raw.products_raw
ORDER BY tax;