-- Check 1: row count (should match the Python output)
SELECT COUNT(*) AS total_rows FROM raw_sales;

-- Check 2: look at a few rows
SELECT TOP 10 * FROM raw_sales;

-- Check 3: data quality problems found in the raw data
SELECT 'Total rows' AS issue, COUNT(*) AS records FROM raw_sales
UNION ALL SELECT 'Cancelled invoices (start with C)', COUNT(*) FROM raw_sales WHERE invoice LIKE 'C%'
UNION ALL SELECT 'Quantity <= 0',               COUNT(*) FROM raw_sales WHERE quantity <= 0
UNION ALL SELECT 'Price <= 0',                  COUNT(*) FROM raw_sales WHERE price <= 0
UNION ALL SELECT 'Missing customer_id',         COUNT(*) FROM raw_sales WHERE customer_id IS NULL
UNION ALL SELECT 'Missing description',         COUNT(*) FROM raw_sales WHERE description IS NULL
UNION ALL SELECT 'Non-product stock codes (POST, M, BANK CHARGES etc.)',
                                                COUNT(*) FROM raw_sales WHERE stock_code NOT LIKE '[0-9]%'
UNION ALL SELECT 'Exact duplicate rows (extra copies)',
       COALESCE(SUM(c - 1), 0)
FROM (SELECT COUNT(*) AS c FROM raw_sales
      GROUP BY invoice, stock_code, description, quantity, invoice_date, price, customer_id, country
      HAVING COUNT(*) > 1) d;