-- 01_checks.sql
-- What is actually in the file, before any analysis. Table: retail.online_retail_ii
-- Predict first: how many of the 1,067,371 lines have no Customer ID, and what share of the
-- money do they carry?

-- Size and span
SELECT COUNT(*) AS line_count,
       COUNT(DISTINCT invoice_no) AS invoices,
       COUNT(DISTINCT customer_id) AS customer_ids,
       COUNT(DISTINCT stock_code) AS stock_codes,
       COUNT(DISTINCT country) AS countries,
       MIN(invoice_date) AS first_date,
       MAX(invoice_date) AS last_date
FROM retail.online_retail_ii;

-- Exact duplicate lines: same invoice, product, quantity, date, price, customer and country.
-- There is no natural key, so nothing is deleted; this is the size of the problem.
SELECT COUNT(*) AS duplicate_groups,
       SUM(n) - COUNT(*) AS extra_lines,
       ROUND(SUM((n - 1) * quantity * price), 2) AS extra_value
FROM (
  SELECT invoice_no, stock_code, quantity, invoice_date, price, customer_id, country, COUNT(*) AS n
  FROM retail.online_retail_ii
  GROUP BY invoice_no, stock_code, quantity, invoice_date, price, customer_id, country
  HAVING COUNT(*) > 1
) d;

-- Lines with no customer, and the money they carry
SELECT CASE WHEN customer_id IS NULL THEN 'no customer id' ELSE 'has customer id' END AS customer,
       COUNT(*) AS line_count,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_line_count,
       ROUND(SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 2) AS gross_sales,
       ROUND(100 * SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END)
             / SUM(SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END)) OVER (), 2) AS pct_of_gross
FROM retail.online_retail_ii
GROUP BY customer;

-- Negative quantities: credit notes (invoice starts with C) against zero-value stock corrections
SELECT CASE WHEN invoice_no LIKE 'C%' THEN 'credit note (C invoice)' ELSE 'other invoice' END AS kind,
       COUNT(*) AS line_count,
       COUNT(DISTINCT invoice_no) AS invoices,
       ROUND(SUM(quantity * price), 2) AS value
FROM retail.online_retail_ii
WHERE quantity < 0
GROUP BY kind;

-- Prices at or below zero: free lines, and five bad-debt write-offs
SELECT CASE WHEN price < 0 THEN 'negative price' WHEN price = 0 THEN 'zero price' ELSE 'positive price' END AS price_kind,
       COUNT(*) AS line_count,
       ROUND(SUM(quantity * price), 2) AS value
FROM retail.online_retail_ii
GROUP BY price_kind
ORDER BY price_kind;

SELECT invoice_no, stock_code, description, quantity, invoice_date, price, country
FROM retail.online_retail_ii
WHERE price < 0
ORDER BY invoice_date;

-- Stock codes that are not products: postage, fees, manual adjustments, samples, bad debt
SELECT CASE WHEN stock_code IN ('POST','DOT','M','D','BANK CHARGES','AMAZONFEE','B','CRUK','S',
                               'ADJUST','ADJUST2','C2','TEST001','TEST002')
            THEN 'service or adjustment' ELSE 'product' END AS kind,
       COUNT(*) AS line_count,
       COUNT(DISTINCT stock_code) AS codes,
       ROUND(SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 2) AS gross_sales,
       ROUND(SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END), 2) AS credited
FROM retail.online_retail_ii
GROUP BY kind;
