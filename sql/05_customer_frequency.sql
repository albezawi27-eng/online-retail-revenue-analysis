-- 05_customer_frequency.sql
-- Who comes back and who never does: how many accounts buy once, and what those accounts are worth.
-- Table: retail.online_retail_ii. Sales lines only, customers with a Customer ID.
-- Predict first: what share of revenue comes from customers who bought exactly once?

WITH cust AS (
  SELECT customer_id,
         COUNT(DISTINCT invoice_no) AS orders,
         COUNT(DISTINCT LEFT(invoice_date, 7)) AS months_active,
         SUM(quantity * price) AS revenue
  FROM retail.online_retail_ii
  WHERE quantity > 0 AND price > 0 AND customer_id IS NOT NULL
  GROUP BY customer_id
)
SELECT CASE WHEN orders = 1 THEN '1 order'
            WHEN orders <= 3 THEN '2-3'
            WHEN orders <= 10 THEN '4-10'
            WHEN orders <= 30 THEN '11-30'
            ELSE '31 or more' END AS order_band,
       COUNT(*) AS customers,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_customers,
       ROUND(SUM(revenue), 2) AS revenue,
       ROUND(100 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 2) AS pct_revenue,
       ROUND(AVG(revenue), 2) AS avg_revenue_per_customer
FROM cust
GROUP BY order_band
ORDER BY MIN(orders);

-- The same customers by how many different months they bought in
WITH cust AS (
  SELECT customer_id,
         COUNT(DISTINCT LEFT(invoice_date, 7)) AS months_active,
         SUM(quantity * price) AS revenue
  FROM retail.online_retail_ii
  WHERE quantity > 0 AND price > 0 AND customer_id IS NOT NULL
  GROUP BY customer_id
)
SELECT CASE WHEN months_active = 1 THEN '1 month'
            WHEN months_active <= 3 THEN '2-3'
            WHEN months_active <= 6 THEN '4-6'
            WHEN months_active <= 12 THEN '7-12'
            ELSE '13 or more' END AS months_band,
       COUNT(*) AS customers,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_customers,
       ROUND(100 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 2) AS pct_revenue
FROM cust
GROUP BY months_band
ORDER BY MIN(months_active);

-- Order size, for context on what kind of store this is
WITH invoice AS (
  SELECT invoice_no, SUM(quantity * price) AS order_value
  FROM retail.online_retail_ii
  WHERE quantity > 0 AND price > 0
  GROUP BY invoice_no
),
ranked AS (
  SELECT order_value, ROW_NUMBER() OVER (ORDER BY order_value) AS rn, COUNT(*) OVER () AS n
  FROM invoice
)
SELECT COUNT(*) AS invoices,
       ROUND(AVG(order_value), 2) AS mean_order_value,
       ROUND(MAX(CASE WHEN rn = CEIL(n * 0.25) THEN order_value END), 2) AS p25,
       ROUND(MAX(CASE WHEN rn = CEIL(n * 0.50) THEN order_value END), 2) AS median,
       ROUND(MAX(CASE WHEN rn = CEIL(n * 0.75) THEN order_value END), 2) AS p75,
       ROUND(MAX(order_value), 2) AS largest
FROM ranked;
