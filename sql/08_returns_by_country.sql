-- 08_returns_by_country.sql
-- Whether the money comes back more from abroad, and whether a country's rate is really one account.
-- Table: retail.online_retail_ii. Product codes only, the two cancelled orders left in.
-- Predict first: which country outside the UK has the highest product credit rate, and how many
-- accounts does it have?

-- Home market against the rest
SELECT CASE WHEN country = 'United Kingdom' THEN 'United Kingdom' ELSE 'rest of the world' END AS market,
       COUNT(*) AS line_count,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_line_count,
       COUNT(DISTINCT customer_id) AS customers,
       ROUND(SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 2) AS product_sales,
       ROUND(100 * SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END)
             / SUM(SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END)) OVER (), 2) AS pct_of_sales,
       ROUND(100 * SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END)
             / SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 2) AS pct_credited
FROM retail.online_retail_ii
WHERE stock_code NOT IN ('POST','DOT','M','D','BANK CHARGES','AMAZONFEE','B','CRUK','S',
                         'ADJUST','ADJUST2','C2','TEST001','TEST002')
GROUP BY market;

-- Every country with more than £50,000 of product sales, and what its rate looks like with its
-- largest creditor removed
WITH per_customer AS (
  SELECT country, customer_id,
         SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END) AS sales,
         SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END) AS credited
  FROM retail.online_retail_ii
  WHERE customer_id IS NOT NULL
    AND stock_code NOT IN ('POST','DOT','M','D','BANK CHARGES','AMAZONFEE','B','CRUK','S',
                           'ADJUST','ADJUST2','C2','TEST001','TEST002')
  GROUP BY country, customer_id
),
ranked AS (
  SELECT country, customer_id, sales, credited,
         ROW_NUMBER() OVER (PARTITION BY country ORDER BY credited DESC) AS credit_rank
  FROM per_customer
)
SELECT country,
       COUNT(*) AS accounts,
       ROUND(SUM(sales), 0) AS product_sales,
       ROUND(SUM(credited), 0) AS credited,
       ROUND(100 * SUM(credited) / SUM(sales), 2) AS pct_credited,
       ROUND(MAX(CASE WHEN credit_rank = 1 THEN credited END), 0) AS largest_account_credited,
       ROUND(100 * MAX(CASE WHEN credit_rank = 1 THEN credited END) / SUM(credited), 0) AS pct_of_credits_from_one_account,
       ROUND(100 * SUM(CASE WHEN credit_rank > 1 THEN credited ELSE 0 END)
             / NULLIF(SUM(CASE WHEN credit_rank > 1 THEN sales ELSE 0 END), 0), 2) AS pct_credited_without_it
FROM ranked
GROUP BY country
HAVING SUM(sales) > 50000
ORDER BY product_sales DESC;
