-- =============================================================
-- 03_clean_customers.sql
-- Purpose: Clean and normalize data from zoho_raw.customers_raw
-- =============================================================

-- 1. Create clean schema if not exists
CREATE SCHEMA IF NOT EXISTS zoho_clean;

-- 2. Drop table if re-running script
DROP TABLE IF EXISTS zoho_clean.customers;

-- 3. Create cleaned customers table
CREATE TABLE zoho_clean.customers AS
WITH base AS (
	SELECT
		customer_id,
		INITCAP(first_name) AS first_name,
		INITCAP(last_name) AS last_name,
		INITCAP(company) AS company,

		-- Email: keep as-is for now
		email,

		-- Phone: normalize or set to NULL
		CASE
			WHEN phone ILIKE 'N/A' OR TRIM(phone) = '' THEN NULL
			WHEN phone ~ '^\+?[0-9 \-]+$'
				THEN REGEXP_REPLACE(phone, '[^0-9+]', '', 'g') -- keep + digits only
			ELSE NULL
		END AS phone,

		-- GSTIN: NULL if missing
		NULLIF(gstin, '') AS gstin,

		-- Address: keep as-is
		billing_address
	FROM zoho_raw.customers_raw
),

-- 4. Flag invalid emails
flagged AS (
	SELECT *,
		CASE
			WHEN email ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'
				THEN TRUE
			ELSE FALSE
		END AS is_valid_email
	FROM base
),

-- 5. Deduplicate:
-- Strategy = keep first row per email, prefer rows with valid phone
ranked AS (
	SELECT *,
		ROW_NUMBER() OVER (
			PARTITION BY email
			ORDER BY (phone IS NOT NULL) DESC, customer_id
		) AS rn
	FROM flagged
)

-- 6. Keep only best row per email
SELECT *
FROM ranked
WHERE rn = 1;

-- Data Validation

-- 1. Row Counts
SELECT COUNT(*) FROM zoho_clean.customers;

-- 2. Invalid emails remaining
SELECT COUNT(*)
FROM zoho_clean.customers
WHERE is_valid_email = FALSE;

-- 3. Null phone count
SELECT COUNT(*)
FROM zoho_clean.customers
WHERE phone IS NULL;

-- 4. Any lingering duplicates
SELECT email, COUNT(*)
FROM zoho_clean.customers
GROUP BY email
HAVING COUNT(*) > 1;