-- 04_product_concentration.sql
-- The same question for products: how much of the money sits in how few of them.
-- Table: retail.online_retail_ii. Product codes only.
-- Predict first: what share of product revenue do the top 10 products carry?

WITH prod AS (
  SELECT stock_code, SUM(quantity * price) AS revenue
  FROM retail.online_retail_ii
  WHERE quantity > 0 AND price > 0
    AND stock_code NOT IN ('POST','DOT','M','D','BANK CHARGES','AMAZONFEE','B','CRUK','S',
                           'ADJUST','ADJUST2','C2','TEST001','TEST002')
  GROUP BY stock_code
),
ranked AS (
  SELECT revenue,
         ROW_NUMBER() OVER (ORDER BY revenue DESC) AS rank_desc,
         COUNT(*) OVER () AS n,
         SUM(revenue) OVER () AS total
  FROM prod
)
SELECT MAX(n) AS products,
       ROUND(MAX(total), 2) AS revenue,
       ROUND(100 * SUM(CASE WHEN rank_desc <= 10 THEN revenue ELSE 0 END) / MAX(total), 2) AS top_10,
       ROUND(100 * SUM(CASE WHEN rank_desc <= 50 THEN revenue ELSE 0 END) / MAX(total), 2) AS top_50,
       ROUND(100 * SUM(CASE WHEN rank_desc <= CEIL(0.05 * n) THEN revenue ELSE 0 END) / MAX(total), 2) AS top_5pct,
       ROUND(100 * SUM(CASE WHEN rank_desc <= CEIL(0.20 * n) THEN revenue ELSE 0 END) / MAX(total), 2) AS top_20pct
FROM ranked;

-- How many products carry half the money
WITH prod AS (
  SELECT stock_code, SUM(quantity * price) AS revenue
  FROM retail.online_retail_ii
  WHERE quantity > 0 AND price > 0
    AND stock_code NOT IN ('POST','DOT','M','D','BANK CHARGES','AMAZONFEE','B','CRUK','S',
                           'ADJUST','ADJUST2','C2','TEST001','TEST002')
  GROUP BY stock_code
),
ranked AS (
  SELECT revenue, ROW_NUMBER() OVER (ORDER BY revenue DESC) AS rank_desc, SUM(revenue) OVER () AS total
  FROM prod
),
running AS (
  SELECT revenue, rank_desc, total, SUM(revenue) OVER (ORDER BY rank_desc) AS cum
  FROM ranked
)
SELECT MAX(rank_desc) AS products,
       MIN(CASE WHEN cum >= 0.50 * total THEN rank_desc END) AS products_for_half,
       MIN(CASE WHEN cum >= 0.80 * total THEN rank_desc END) AS products_for_80pct
FROM running;

-- The twelve best sellers, counting every sale line
SELECT stock_code,
       MIN(description) AS description,
       SUM(quantity) AS units,
       COUNT(DISTINCT invoice_no) AS invoices,
       ROUND(SUM(quantity * price), 2) AS revenue
FROM retail.online_retail_ii
WHERE quantity > 0 AND price > 0
  AND stock_code NOT IN ('POST','DOT','M','D','BANK CHARGES','AMAZONFEE','B','CRUK','S',
                         'ADJUST','ADJUST2','C2','TEST001','TEST002')
GROUP BY stock_code
ORDER BY revenue DESC
LIMIT 12;

-- Cumulative curve for the chart
WITH prod AS (
  SELECT stock_code, SUM(quantity * price) AS revenue
  FROM retail.online_retail_ii
  WHERE quantity > 0 AND price > 0
    AND stock_code NOT IN ('POST','DOT','M','D','BANK CHARGES','AMAZONFEE','B','CRUK','S',
                           'ADJUST','ADJUST2','C2','TEST001','TEST002')
  GROUP BY stock_code
),
grouped AS (
  SELECT NTILE(100) OVER (ORDER BY revenue DESC) AS pct_of_products, revenue
  FROM prod
)
SELECT pct_of_products,
       ROUND(SUM(revenue), 2) AS revenue_in_group,
       ROUND(100 * SUM(SUM(revenue)) OVER (ORDER BY pct_of_products)
             / SUM(SUM(revenue)) OVER (), 2) AS cumulative_pct_of_revenue
FROM grouped
GROUP BY pct_of_products
ORDER BY pct_of_products;
