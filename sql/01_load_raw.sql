-- 01_load_raw.sql
CREATE SCHEMA IF NOT EXISTS zoho_raw;

-- Customers table
CREATE TABLE IF NOT EXISTS zoho_raw.customers_raw (
	Customer_ID	TEXT,
	First_Name	TEXT,
	Last_Name	TEXT,
	Company		TEXT,
	Email		TEXT,
	Phone		TEXT,
	Billing_Address	TEXT,
	GSTIN		TEXT
);

-- Products table
CREATE TABLE IF NOT EXISTS zoho_raw.products_raw (
	SKU				TEXT,
	Product_Name	TEXT,
	Category		TEXT,
	Description		TEXT,
	Unit			TEXT,
	Selling_Price	TEXT,
	Cost_Price		TEXT,
	Opening_Stock	TEXT,
	Reorder_Level	TEXT,
	Tax				TEXT
);

-- Sales Orders table
CREATE TABLE IF NOT EXISTS zoho_raw.sales_orders_raw (
	Order_ID		TEXT,
	Customer_ID		TEXT,
	Order_Date		TEXT,
	Product_SKU		TEXT,
	Quantity		TEXT,
	Unit_Price		TEXT,
	Total_Amount	TEXT,
	Payment_Status	TEXT
);