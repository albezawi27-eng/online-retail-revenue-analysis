-- 07_returns_by_product.sql
-- What takes the money back, and how much of it is a product coming back at all.
-- Table: retail.online_retail_ii.
-- Predict first: of the value credited back on credit notes, what share sits on the 14 service
-- and adjustment codes rather than on products?

-- Credit notes by stock code group
SELECT CASE WHEN stock_code IN ('POST','DOT','M','D','BANK CHARGES','AMAZONFEE','B','CRUK','S',
                               'ADJUST','ADJUST2','C2','TEST001','TEST002')
            THEN 'service or adjustment' ELSE 'product' END AS kind,
       COUNT(*) AS credit_lines,
       ROUND(SUM(-quantity * price), 2) AS credited,
       ROUND(100 * SUM(-quantity * price) / SUM(SUM(-quantity * price)) OVER (), 2) AS pct_of_credits
FROM retail.online_retail_ii
WHERE invoice_no LIKE 'C%'
GROUP BY kind;

-- The individual codes that carry the credits
SELECT stock_code,
       MIN(description) AS description,
       COUNT(*) AS credit_lines,
       ROUND(SUM(-quantity * price), 2) AS credited
FROM retail.online_retail_ii
WHERE invoice_no LIKE 'C%'
GROUP BY stock_code
ORDER BY credited DESC
LIMIT 15;

-- Product return rate, and the same rate after removing two orders that were cancelled
-- minutes after they were raised
SELECT 'all product lines' AS basis,
       ROUND(SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 2) AS product_sales,
       ROUND(SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END), 2) AS product_credited,
       ROUND(100 * SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END)
             / SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 2) AS pct_credited
FROM retail.online_retail_ii
WHERE stock_code NOT IN ('POST','DOT','M','D','BANK CHARGES','AMAZONFEE','B','CRUK','S',
                         'ADJUST','ADJUST2','C2','TEST001','TEST002')
UNION ALL
SELECT 'without stock codes 23843 and 23166',
       ROUND(SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 2),
       ROUND(SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END), 2),
       ROUND(100 * SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END)
             / SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 2)
FROM retail.online_retail_ii
WHERE stock_code NOT IN ('POST','DOT','M','D','BANK CHARGES','AMAZONFEE','B','CRUK','S',
                         'ADJUST','ADJUST2','C2','TEST001','TEST002','23843','23166');

-- The two orders behind that, in full
SELECT invoice_no, stock_code, MIN(description) AS description, quantity, invoice_date, price, customer_id
FROM retail.online_retail_ii
WHERE stock_code IN ('23843','23166')
  AND (invoice_no IN ('541431','C541433','581483','C581484'))
GROUP BY invoice_no, stock_code, quantity, invoice_date, price, customer_id
ORDER BY stock_code, invoice_date;

-- How concentrated the product credits are
WITH prod AS (
  SELECT stock_code, SUM(-quantity * price) AS credited
  FROM retail.online_retail_ii
  WHERE invoice_no LIKE 'C%'
    AND stock_code NOT IN ('POST','DOT','M','D','BANK CHARGES','AMAZONFEE','B','CRUK','S',
                           'ADJUST','ADJUST2','C2','TEST001','TEST002')
  GROUP BY stock_code
),
ranked AS (
  SELECT credited, ROW_NUMBER() OVER (ORDER BY credited DESC) AS rank_desc,
         COUNT(*) OVER () AS n, SUM(credited) OVER () AS total
  FROM prod
)
SELECT MAX(n) AS products_with_credits,
       ROUND(MAX(total), 2) AS total_credited,
       ROUND(100 * SUM(CASE WHEN rank_desc <= 3 THEN credited ELSE 0 END) / MAX(total), 2) AS top_3_pct,
       ROUND(100 * SUM(CASE WHEN rank_desc <= 10 THEN credited ELSE 0 END) / MAX(total), 2) AS top_10_pct,
       MIN(CASE WHEN cum >= 0.5 * total THEN rank_desc END) AS products_for_half,
       MIN(CASE WHEN cum >= 0.8 * total THEN rank_desc END) AS products_for_80pct
FROM (SELECT credited, rank_desc, n, total, SUM(credited) OVER (ORDER BY rank_desc) AS cum FROM ranked) x;

-- Does a product return more because it sells more? Products split into ten groups by units sold.
SELECT decile,
       COUNT(*) AS products,
       SUM(sold_units) AS units_sold,
       SUM(returned_units) AS units_returned,
       ROUND(100 * SUM(returned_units) / SUM(sold_units), 2) AS pct_units_returned,
       ROUND(100 * SUM(credited) / SUM(sales), 2) AS pct_value_credited
FROM (
  SELECT stock_code,
         SUM(CASE WHEN quantity > 0 THEN quantity ELSE 0 END) AS sold_units,
         SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity ELSE 0 END) AS returned_units,
         SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END) AS sales,
         SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END) AS credited,
         NTILE(10) OVER (ORDER BY SUM(CASE WHEN quantity > 0 THEN quantity ELSE 0 END) DESC) AS decile
  FROM retail.online_retail_ii
  WHERE stock_code NOT IN ('POST','DOT','M','D','BANK CHARGES','AMAZONFEE','B','CRUK','S',
                           'ADJUST','ADJUST2','C2','TEST001','TEST002','23843','23166')
  GROUP BY stock_code
  HAVING SUM(CASE WHEN quantity > 0 THEN quantity ELSE 0 END) > 0
) p
GROUP BY decile
ORDER BY decile;
