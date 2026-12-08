-- 09_returns_by_customer.sql
-- Whether the big accounts are the ones that send product back, and how quickly it comes back.
-- Table: retail.online_retail_ii. Product codes only; the two cancelled orders are excluded, so
-- that two data-entry errors cannot answer the question.
-- Predict first: is the product credit rate higher for the largest accounts than for the smallest?

WITH cust AS (
  SELECT customer_id,
         SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END) AS sales,
         SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END) AS credited
  FROM retail.online_retail_ii
  WHERE customer_id IS NOT NULL
    AND stock_code NOT IN ('POST','DOT','M','D','BANK CHARGES','AMAZONFEE','B','CRUK','S',
                           'ADJUST','ADJUST2','C2','TEST001','TEST002','23843','23166')
  GROUP BY customer_id
),
banded AS (
  SELECT *, NTILE(5) OVER (ORDER BY sales) AS size_band
  FROM cust
  WHERE sales > 0
)
SELECT size_band,
       COUNT(*) AS customers,
       ROUND(MIN(sales), 2) AS smallest_account,
       ROUND(MAX(sales), 2) AS largest_account,
       ROUND(SUM(sales), 2) AS product_sales,
       ROUND(SUM(credited), 2) AS credited,
       ROUND(100 * SUM(credited) / SUM(sales), 2) AS pct_credited
FROM banded
GROUP BY size_band
ORDER BY size_band;

-- How much of all the credited value sits in the ten largest creditors
WITH cust AS (
  SELECT customer_id, SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END) AS credited
  FROM retail.online_retail_ii
  WHERE customer_id IS NOT NULL
  GROUP BY customer_id
),
ranked AS (
  SELECT credited, ROW_NUMBER() OVER (ORDER BY credited DESC) AS rank_desc,
         COUNT(*) OVER () AS n, SUM(credited) OVER () AS total
  FROM cust
  WHERE credited > 0
)
SELECT MAX(n) AS accounts_with_credits,
       ROUND(MAX(total), 2) AS credited_to_accounts,
       ROUND(100 * SUM(CASE WHEN rank_desc <= 10 THEN credited ELSE 0 END) / MAX(total), 2) AS top_10_pct,
       ROUND(100 * SUM(CASE WHEN rank_desc <= CEIL(0.01 * n) THEN credited ELSE 0 END) / MAX(total), 2) AS top_1pct
FROM ranked;

-- The ten largest creditors, with what they buy
SELECT customer_id, MIN(country) AS country,
       COUNT(DISTINCT invoice_no) AS invoices,
       ROUND(SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 2) AS sales,
       ROUND(SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END), 2) AS credited,
       ROUND(100 * SUM(CASE WHEN invoice_no LIKE 'C%' THEN -quantity * price ELSE 0 END)
             / NULLIF(SUM(CASE WHEN quantity > 0 AND price > 0 THEN quantity * price ELSE 0 END), 0), 2) AS pct_credited
FROM retail.online_retail_ii
WHERE customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY credited DESC
LIMIT 10;

-- How long after the sale the credit note lands: each credit line matched to the most recent
-- earlier sale of the same product to the same customer
WITH credit AS (
  SELECT customer_id, stock_code, invoice_date AS credit_date, -quantity * price AS value
  FROM retail.online_retail_ii
  WHERE invoice_no LIKE 'C%' AND customer_id IS NOT NULL
    AND stock_code NOT IN ('POST','DOT','M','D','BANK CHARGES','AMAZONFEE','B','CRUK','S',
                           'ADJUST','ADJUST2','C2','TEST001','TEST002','23843','23166')
),
sale AS (
  SELECT customer_id, stock_code, invoice_date AS sale_date
  FROM retail.online_retail_ii
  WHERE quantity > 0 AND price > 0 AND customer_id IS NOT NULL
),
matched AS (
  SELECT c.value, c.credit_date,
         (SELECT MAX(s.sale_date) FROM sale s
          WHERE s.customer_id = c.customer_id
            AND s.stock_code = c.stock_code
            AND s.sale_date < c.credit_date) AS last_sale
  FROM credit c
)
SELECT CASE WHEN last_sale IS NULL THEN 'no earlier sale found'
            WHEN TIMESTAMPDIFF(DAY, last_sale, credit_date) <= 7 THEN '1-7 days'
            WHEN TIMESTAMPDIFF(DAY, last_sale, credit_date) <= 30 THEN '8-30 days'
            WHEN TIMESTAMPDIFF(DAY, last_sale, credit_date) <= 90 THEN '31-90 days'
            WHEN TIMESTAMPDIFF(DAY, last_sale, credit_date) <= 180 THEN '91-180 days'
            ELSE 'over 180 days' END AS days_after_sale,
       COUNT(*) AS credit_lines,
       ROUND(SUM(value), 2) AS credited,
       ROUND(100 * SUM(value) / SUM(SUM(value)) OVER (), 2) AS pct_of_credited
FROM matched
GROUP BY days_after_sale
ORDER BY MIN(CASE WHEN last_sale IS NULL THEN 99999
                  ELSE TIMESTAMPDIFF(DAY, last_sale, credit_date) END);
