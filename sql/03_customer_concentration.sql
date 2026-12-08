-- 03_customer_concentration.sql
-- Where the money comes from: how much of it sits in how few accounts.
-- Table: retail.online_retail_ii. Sales lines only, customers with a Customer ID.
-- Predict first: what share of revenue do the top 1% of accounts carry?

WITH cust AS (
  SELECT customer_id, SUM(quantity * price) AS revenue
  FROM retail.online_retail_ii
  WHERE quantity > 0 AND price > 0 AND customer_id IS NOT NULL
  GROUP BY customer_id
),
ranked AS (
  SELECT revenue,
         ROW_NUMBER() OVER (ORDER BY revenue DESC) AS rank_desc,
         COUNT(*) OVER () AS n,
         SUM(revenue) OVER () AS total
  FROM cust
)
SELECT MAX(n) AS customers,
       ROUND(MAX(total), 2) AS revenue,
       ROUND(100 * SUM(CASE WHEN rank_desc <= CEIL(0.01 * n) THEN revenue ELSE 0 END) / MAX(total), 2) AS top_1pct,
       ROUND(100 * SUM(CASE WHEN rank_desc <= CEIL(0.05 * n) THEN revenue ELSE 0 END) / MAX(total), 2) AS top_5pct,
       ROUND(100 * SUM(CASE WHEN rank_desc <= CEIL(0.10 * n) THEN revenue ELSE 0 END) / MAX(total), 2) AS top_10pct,
       ROUND(100 * SUM(CASE WHEN rank_desc <= CEIL(0.20 * n) THEN revenue ELSE 0 END) / MAX(total), 2) AS top_20pct
FROM ranked;

-- How many accounts carry half the money, and how many carry 80%
WITH cust AS (
  SELECT customer_id, SUM(quantity * price) AS revenue
  FROM retail.online_retail_ii
  WHERE quantity > 0 AND price > 0 AND customer_id IS NOT NULL
  GROUP BY customer_id
),
ranked AS (
  SELECT revenue, ROW_NUMBER() OVER (ORDER BY revenue DESC) AS rank_desc, SUM(revenue) OVER () AS total
  FROM cust
),
running AS (
  SELECT revenue, rank_desc, total, SUM(revenue) OVER (ORDER BY rank_desc) AS cum
  FROM ranked
)
SELECT MAX(rank_desc) AS customers,
       MIN(CASE WHEN cum >= 0.50 * total THEN rank_desc END) AS accounts_for_half,
       MIN(CASE WHEN cum >= 0.80 * total THEN rank_desc END) AS accounts_for_80pct,
       ROUND(100 * MIN(CASE WHEN cum >= 0.50 * total THEN rank_desc END) / MAX(rank_desc), 2) AS pct_accounts_for_half
FROM running;

-- The ten largest accounts, and what they carry
SELECT customer_id,
       MIN(country) AS country,
       COUNT(DISTINCT invoice_no) AS invoices,
       COUNT(DISTINCT LEFT(invoice_date, 7)) AS months_active,
       ROUND(SUM(quantity * price), 2) AS revenue,
       ROUND(100 * SUM(quantity * price) / (SELECT SUM(quantity * price) FROM retail.online_retail_ii
                                            WHERE quantity > 0 AND price > 0), 2) AS pct_of_all_sales
FROM retail.online_retail_ii
WHERE quantity > 0 AND price > 0 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY revenue DESC
LIMIT 10;

-- Cumulative curve for the chart: 100 equal groups of accounts, largest first
WITH cust AS (
  SELECT customer_id, SUM(quantity * price) AS revenue
  FROM retail.online_retail_ii
  WHERE quantity > 0 AND price > 0 AND customer_id IS NOT NULL
  GROUP BY customer_id
),
grouped AS (
  SELECT NTILE(100) OVER (ORDER BY revenue DESC) AS pct_of_accounts, revenue
  FROM cust
)
SELECT pct_of_accounts,
       ROUND(SUM(revenue), 2) AS revenue_in_group,
       ROUND(100 * SUM(SUM(revenue)) OVER (ORDER BY pct_of_accounts)
             / SUM(SUM(revenue)) OVER (), 2) AS cumulative_pct_of_revenue
FROM grouped
GROUP BY pct_of_accounts
ORDER BY pct_of_accounts;
