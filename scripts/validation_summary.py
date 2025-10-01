# validation_summary.py
# Purpose: To validate the data cleaning process and provide a business-friendly Excel summary

import pandas as pd
from openpyxl import load_workbook
from openpyxl.styles import PatternFill

# Load cleaned tables
customers = pd.read_csv('data/processed/customers_clean.csv', dtype={'phone': str})
products = pd.read_csv('data/processed/products_clean.csv')
sales_orders = pd.read_csv('data/processed/sales_orders_clean.csv')
customer_id_mapping = pd.read_csv('data/processed/customer_id_mapping.csv')

# Get the data ready for work
products['has_name'] = products['has_name'].map({'t': True, 'f': False})
customers['is_valid_email'] = customers['is_valid_email'].map({'t': True, 'f': False})
sales_orders['is_zero_qty'] = sales_orders['is_zero_qty'].map({'t': True, 'f': False})
sales_orders['is_negative_qty'] = sales_orders['is_negative_qty'].map({'t': True, 'f': False})
sales_orders['is_invalid_sku'] = sales_orders['is_invalid_sku'].map({'t': True, 'f': False})
sales_orders['is_total_mismatch'] = sales_orders['is_total_mismatch'].map({'t': True, 'f': False})

# ---------- 1. Customers Summary ------------
customers_summary = pd.DataFrame({
    'Total Customers': [len(customers)],
    'Missing Email': [customers['email'].isna().sum() + (customers['email'].str.strip() == '').sum()],
    'Valid Email': [customers['is_valid_email'].sum()],
    'Missing Phone': [customers['phone'].isna().sum() + (customers['phone'].str.strip() == '').sum()]
})

# ---------- 2. Products Summary ------------
products_summary = pd.DataFrame({
    'Total Products': [len(products)],
    'Missing Product Name': [len(products) - products['has_name'].sum()],
    'Distinct Categories': [products['category'].nunique()],
    'Non-standard Units': [len(products[products['unit'] != 'pcs'])],
    'Missing Selling Price': [products['selling_price'].isna().sum()],
    'Missing Cost Price': [products['cost_price'].isna().sum()] 
})

# ---------- 3. Sales Orders Summary ------------
sales_summary = pd.DataFrame({
    'Total Orders': [len(sales_orders)],
    'Zero Quantity Orders': [sales_orders['is_zero_qty'].sum()],
    'Negative Quantity Orders': [sales_orders['is_negative_qty'].sum()],
    'Invalid Product Orders': [sales_orders['is_invalid_sku'].sum()],
    'Total Mismatch Orders': [sales_orders['is_total_mismatch'].sum()],
    'Distinct Customers in Orders': [sales_orders['customer_id'].nunique()],
    'Distinct Products in Orders': [sales_orders['product_sku'].nunique()]
})

# ---------- 4. Referential Integrity ------------

# Apply mapping: replace old_customer_id with new_customer_id if available
sales_orders = sales_orders.merge(
    customer_id_mapping,
    left_on="customer_id",
    right_on="old_customer_id",
    how="left"
)
sales_orders["resolved_customer_id"] = sales_orders["new_customer_id"].fillna(sales_orders["customer_id"])

# Orphan customers: resolved IDs not in cleaned customers
orphan_customers = pd.DataFrame({
    'Orphan Customers': [len(sales_orders[~sales_orders['resolved_customer_id'].isin(customers['customer_id'])])]
})

orphan_products = pd.DataFrame({
    'Orphan Products': [len(sales_orders[~sales_orders['product_sku'].isin(products['sku'])])]
})

# ---------- 5. Revenue & KPIs ------------
sales_orders['recalc_total'] = sales_orders['quantity'] * sales_orders['unit_price']
revenue_summary = pd.DataFrame({
    'Total Revenue': [sales_orders['recalc_total'].sum()],
    'Average Order Value': [sales_orders['recalc_total'].mean()]
})

top_products = sales_orders.groupby('product_sku')['quantity'].sum().reset_index()
top_products = top_products.merge(products[['sku', 'product_name']], left_on='product_sku', right_on='sku', how='left')
top_products = top_products.sort_values('quantity', ascending=False).head(5)[['product_sku', 'product_name', 'quantity']]

top_customers = sales_orders.groupby('resolved_customer_id')['recalc_total'].sum().reset_index()
top_customers = top_customers.merge(customers[['customer_id', 'first_name', 'last_name']], left_on='resolved_customer_id', right_on="customer_id", how='left')
top_customers = top_customers.sort_values('recalc_total', ascending=False).head(5)[['resolved_customer_id', 'first_name', 'last_name', 'recalc_total']]

# ---------- 6. Export to Excel ------------
output_file = 'data/processed/zoho_data_cleaning_validation.xlsx'
with pd.ExcelWriter(output_file, engine='openpyxl') as writer:
    customers_summary.to_excel(writer, sheet_name='Customers Summary', index=False)
    products_summary.to_excel(writer, sheet_name='Products Summary', index=False)
    sales_summary.to_excel(writer, sheet_name='Sales Orders Summary', index=False)
    orphan_customers.to_excel(writer, sheet_name='Orphan Customers', index=False)
    orphan_products.to_excel(writer, sheet_name='Orphan Products', index=False)
    revenue_summary.to_excel(writer, sheet_name='Revenue & KPIs', index=False)
    top_products.to_excel(writer, sheet_name='Top Products', index=False)
    top_customers.to_excel(writer, sheet_name='Top Customers', index=False)

# ---------- 7. Conditional Formatting ------------
wb = load_workbook(output_file)

# Define fills
red_fill = PatternFill(start_color="FFC7CE", end_color="FFC7CE", fill_type="solid") # red
yellow_fill = PatternFill(start_color="FFEB9C", end_color="FFEB9C", fill_type="solid") # yellow
green_fill = PatternFill(start_color="C6EFCE", end_color="C6EFCE", fill_type="solid") # green

# Apply conditional formatting to summaries
def highlight_nonzero(sheet_name, start_row=2):
    ws = wb[sheet_name]
    for row in ws.iter_rows(min_row=start_row, max_col=ws.max_column, max_row=ws.max_row):
        for cell in row:
            if isinstance(cell.value, (int, float)) and cell.value > 0:
                cell.fill = red_fill

highlight_nonzero("Customers Summary")
highlight_nonzero("Products Summary")
highlight_nonzero("Sales Orders Summary")
highlight_nonzero("Orphan Customers")
highlight_nonzero("Orphan Products")

# Highligh positives (good KPIs) in green
ws = wb["Revenue & KPIs"]
for row in ws.iter_rows(min_row=2, max_row=2):
    for cell in row:
        if isinstance(cell.value, (int, float)) and cell.value > 0:
            cell.fill = green_fill

wb.save(output_file)
print("Validation workbook with conditional formatting exported successfully!")