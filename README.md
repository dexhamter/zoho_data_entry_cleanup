# Zoho Inventory Data Cleaning & Validation

A complete workflow to clean, transform, validate, and summarize Zoho Inventory CSV data. This project demonstrates end-to-end data cleaning using **SQL**, **Python**, and **Excel**, with an emphasis on referential integrity, data quality, and actionable insights.

---
## 📂 Project Structure

``` graphql
zoho_data_entry_cleanup/  
├─ data/  
│ ├─ raw/ # Original CSVs (Customers, Products, Sales Orders)  
│ ├─ processed/ # Cleaned CSVs and validation Excel outputs  
│ ├─ change_logs/ # Individual and combined change logs  
├─ sql/ # SQL scripts for loading, cleaning, and validation  
├─ scripts/ # Python scripts for validation and Excel exports   
├─ README.md # Project overview and instructions  
├─ .gitignore # Excluded files/folders (processed data, caches)
```

---
## 🛠 Technologies Used

- **SQL (PostgreSQL)** – Data loading, cleaning, transformation, referential integrity
- **Python** – Data validation, Excel exports, conditional formatting (`pandas`, `openpyxl`)
- **Excel** – Change logs, before/after comparisons

---

## ⚡ Workflow Overview

```text
Raw CSVs (Customers, Products, Sales Orders)
           │
           ▼
   ┌─────────────────┐
   │  SQL Load into  │
   │   zoho_raw      │
   └─────────────────┘
           │
           ▼
   ┌─────────────────┐
   │  Cleaning &     │
   │  Transformation │
   │  zoho_clean     │
   └─────────────────┘
           │
           ▼
   ┌─────────────────┐
   │  Validation &   │
   │  KPI Summary    │
   │ (Python/Excel)  │
   └─────────────────┘
           │
           ▼
   ┌─────────────────┐
   │ Cleaned CSVs &  │
   │ Change Logs     │
   └─────────────────┘
           │
           ▼
      Ready for Zoho Inventory Import
```

---
## 🚀 How to Run

1. **SQL**
   - Create schemas `zoho_raw` and `zoho_clean`
   - Run scripts in order:
     ```sql
     01_load_raw.sql
     02_explore_*.sql
     03_clean_*.sql
     04_validation_summary.sql
     04b_change_logs.sql
     ```
   - Ensure CSV paths in `COPY` commands match your local `/data/raw/` folder

2. **Python**
   - Install dependencies:
     ```bash
     pip install pandas openpyxl
     ```
   - Run validation script:
     ```bash
     python scripts/validation_summary.py
     ```
   - Generates `zoho_data_cleaning_validation.xlsx` with conditional formatting

---

## 📊 Outputs

- **Cleaned Data**
  - `customers_clean.csv`, `products_clean.csv`, `sales_orders_clean.csv`
- **Validation & KPIs**
  - `zoho_data_cleaning_validation.xlsx`
- **Change Logs**
  - Individual CSVs + combined Excel workbook

---

## 📌 Notes

- Raw CSVs contain simulated data.
- The project demonstrates **data cleaning best practices**, **validation**, and **change tracking**
- Ready to integrate into Zoho Inventory or similar ERP systems

---

## 👀 Sample Screenshot

![Change Log Screenshot](docs/change_log.png)
