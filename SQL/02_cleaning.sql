-- 6.1 Remove exact duplicate rows
DROP TABLE IF EXISTS dedup_sales;
WITH ranked AS (
    SELECT *, ROW_NUMBER() OVER (
               PARTITION BY invoice, stock_code, description, quantity,
                            invoice_date, price, customer_id, country
               ORDER BY (SELECT NULL)) AS rn
    FROM raw_sales
)
SELECT invoice, stock_code, description, quantity, invoice_date, price, customer_id, country
INTO dedup_sales
FROM ranked
WHERE rn = 1;

-- 6.2 Keep cancelled invoices in their own table (not counted as sales)
DROP TABLE IF EXISTS cancelled_sales;
SELECT * INTO cancelled_sales
FROM dedup_sales
WHERE invoice LIKE 'C%';

-- 6.3 Build the clean sales table
--     Rules: not cancelled, quantity > 0, price > 0, real product codes only (start with a digit)
DROP TABLE IF EXISTS clean_sales;
SELECT invoice, stock_code, description, quantity, invoice_date, price, customer_id, country,
       CAST(quantity * price AS DECIMAL(12,2)) AS line_total
INTO clean_sales
FROM dedup_sales
WHERE invoice NOT LIKE 'C%'
  AND quantity > 0
  AND price > 0
  AND stock_code LIKE '[0-9]%';

-- 6.4 Before/after summary (copy this result to Excel later)
SELECT 1 AS step, 'Raw rows' AS stage, COUNT(*) AS row_count FROM raw_sales
UNION ALL SELECT 2, 'After removing exact duplicates',               COUNT(*) FROM dedup_sales
UNION ALL SELECT 3, 'After removing cancelled invoices',             COUNT(*) FROM dedup_sales WHERE invoice NOT LIKE 'C%'
UNION ALL SELECT 4, 'After removing quantity <= 0 or price <= 0',    COUNT(*) FROM dedup_sales WHERE invoice NOT LIKE 'C%' AND quantity > 0 AND price > 0
UNION ALL SELECT 5, 'After removing non-product codes (FINAL clean)', COUNT(*) FROM clean_sales;