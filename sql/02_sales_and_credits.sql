-- 02_sales_and_credits.sql
-- The two numbers everything else is measured against: money in, and money credited back.
-- Table: retail.online_retail_ii
--
-- Definitions fixed here and used in every later file:
--   sales line  = quantity > 0 and price > 0
--   credit line = invoice number starts with C, quantity < 0  (value = -quantity * price)
--   product line = stock code is not one of the 14 service and adjustment codes
--
-- Predict first: what share of gross sales comes back as credit notes over the two years?

SELECT ROUND(SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 2) AS gross_sales,
       ROUND(SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END), 2) AS credited_back,
       ROUND(SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END)
             - SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END), 2) AS net,
       ROUND(100 * SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END)
             / SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 2) AS pct_credited
FROM retail.online_retail_ii;

-- Split by year, because 2011 is not 2010
SELECT LEFT(invoice_date, 4) AS year,
       ROUND(SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 2) AS gross_sales,
       ROUND(SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END), 2) AS credited_back,
       ROUND(100 * SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END)
             / SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 2) AS pct_credited,
       COUNT(DISTINCT invoice_no) AS invoices
FROM retail.online_retail_ii
GROUP BY year
ORDER BY year;

-- Product lines only: this is the number a store owner recognises as sales and returns
SELECT ROUND(SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 2) AS product_sales,
       ROUND(SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END), 2) AS product_credited,
       ROUND(100 * SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END)
             / SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 2) AS pct_credited
FROM retail.online_retail_ii
WHERE stock_code NOT IN ('POST','DOT','M','D','BANK CHARGES','AMAZONFEE','B','CRUK','S',
                         'ADJUST','ADJUST2','C2','TEST001','TEST002');

-- Monthly series, product lines only, for the trend
SELECT LEFT(invoice_date, 7) AS month,
       ROUND(SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 0) AS product_sales,
       ROUND(SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END), 0) AS product_credited,
       COUNT(DISTINCT invoice_no) AS invoices,
       COUNT(DISTINCT customer_id) AS customers
FROM retail.online_retail_ii
WHERE stock_code NOT IN ('POST','DOT','M','D','BANK CHARGES','AMAZONFEE','B','CRUK','S',
                         'ADJUST','ADJUST2','C2','TEST001','TEST002')
GROUP BY month
ORDER BY month;
