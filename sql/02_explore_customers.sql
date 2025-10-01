-- ===================================================================================================
-- 02_explore_customers.sql
-- Purpose: Explore the raw customers table to identify duplicates, missing data, and invalid formats.
-- ===================================================================================================

-- 1. Count total rows
SELECT COUNT(*) AS total_rows
FROM zoho_raw.customers_raw;

-- 2. Check for duplicate emails
SELECT email, COUNT(*) AS cnt
FROM zoho_raw.customers_raw
GROUP BY email
HAVING COUNT(*) > 1;

-- 3. Check for duplicate phone numbers (ignoring NULL/N/A)
SELECT phone, email, COUNT(*) AS cnt
FROM zoho_raw.customers_raw
WHERE phone IS NOT NULL AND TRIM(phone) <> '' AND phone ILIKE 'N/A' = FALSE
GROUP BY phone, email
HAVING COUNT(*) > 1;

-- 4. Invalid email format
SELECT customer_id, email
FROM zoho_raw.customers_raw
WHERE email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$';

-- 5. Missing or placeholder phone numbers
SELECT customer_id, phone
FROM zoho_raw.customers_raw
WHERE phone IS NULL OR TRIM(phone) = '' OR phone ILIKE 'N/A';

-- 6. Check for missing first or last names
SELECT customer_id, first_name, last_name
FROM zoho_raw.customers_raw
WHERE TRIM(first_name) = '' OR TRIM(last_name) = ''
	OR first_name IS NULL OR last_name IS NULL
	OR first_name ILIKE 'N/A' OR last_name ILIKE 'N/A';

-- 7. Check for missing company names
SELECT customer_id, company
FROM zoho_raw.customers_raw
WHERE TRIM(company) = '' OR company IS NULL OR company ILIKE 'N/A';

-- 8. Check for missing GSTIN (if applicable)
SELECT customer_id, gstin
FROM zoho_raw.customers_raw
WHERE TRIM(gstin) = '' OR gstin IS NULL OR gstin ILIKE 'N/A';

-- 9. Quick preview of all columns for the first 10 rows
SELECT *
FROM zoho_raw.customers_raw
LIMIT 10;

SELECT DISTINCT company
FROM zoho_raw.customers_raw;
