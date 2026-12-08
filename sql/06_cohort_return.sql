-- 06_cohort_return.sql
-- Of the customers acquired in each month, how many bought again 1 to 12 months later.
-- Table: retail.online_retail_ii, plus the view retail.customer_months created below.
-- Cohorts are December 2009 to November 2010, the twelve months with a full year of data after them.
-- Predict first: what share of a cohort orders again in the following month?

CREATE OR REPLACE VIEW retail.customer_months AS
SELECT customer_id, LEFT(invoice_date, 7) AS order_month
FROM retail.online_retail_ii
WHERE quantity > 0 AND price > 0 AND customer_id IS NOT NULL
GROUP BY customer_id, order_month;

WITH first_month AS (
  SELECT customer_id, MIN(order_month) AS cohort
  FROM retail.customer_months
  GROUP BY customer_id
),
cohort AS (
  SELECT customer_id, cohort
  FROM first_month
  WHERE cohort BETWEEN '2009-12' AND '2010-11'
),
later AS (
  SELECT c.customer_id, c.cohort,
         TIMESTAMPDIFF(MONTH,
                       STR_TO_DATE(CONCAT(c.cohort, '-01'), '%Y-%m-%d'),
                       STR_TO_DATE(CONCAT(m.order_month, '-01'), '%Y-%m-%d')) AS months_after
  FROM cohort c
  JOIN retail.customer_months m ON m.customer_id = c.customer_id
)
SELECT (SELECT COUNT(*) FROM cohort) AS cohort_customers,
       ROUND(100 * COUNT(DISTINCT CASE WHEN months_after BETWEEN 1 AND 3 THEN customer_id END)
             / (SELECT COUNT(*) FROM cohort), 2) AS pct_again_within_3_months,
       ROUND(100 * COUNT(DISTINCT CASE WHEN months_after BETWEEN 1 AND 6 THEN customer_id END)
             / (SELECT COUNT(*) FROM cohort), 2) AS pct_again_within_6_months,
       ROUND(100 * COUNT(DISTINCT CASE WHEN months_after BETWEEN 1 AND 12 THEN customer_id END)
             / (SELECT COUNT(*) FROM cohort), 2) AS pct_again_within_12_months
FROM later;

-- Month by month, for the chart
WITH first_month AS (
  SELECT customer_id, MIN(order_month) AS cohort
  FROM retail.customer_months
  GROUP BY customer_id
),
cohort AS (
  SELECT customer_id, cohort
  FROM first_month
  WHERE cohort BETWEEN '2009-12' AND '2010-11'
),
later AS (
  SELECT c.customer_id,
         TIMESTAMPDIFF(MONTH,
                       STR_TO_DATE(CONCAT(c.cohort, '-01'), '%Y-%m-%d'),
                       STR_TO_DATE(CONCAT(m.order_month, '-01'), '%Y-%m-%d')) AS months_after
  FROM cohort c
  JOIN retail.customer_months m ON m.customer_id = c.customer_id
)
SELECT months_after,
       COUNT(DISTINCT customer_id) AS customers_who_ordered,
       ROUND(100 * COUNT(DISTINCT customer_id) / (SELECT COUNT(*) FROM cohort), 2) AS pct_of_cohort
FROM later
WHERE months_after BETWEEN 1 AND 12
GROUP BY months_after
ORDER BY months_after;

-- Cumulative: the share of the cohort that has ordered again by month n, for the chart
WITH first_month AS (
  SELECT customer_id, MIN(order_month) AS cohort
  FROM retail.customer_months
  GROUP BY customer_id
),
cohort AS (
  SELECT customer_id, cohort
  FROM first_month
  WHERE cohort BETWEEN '2009-12' AND '2010-11'
),
later AS (
  SELECT c.customer_id,
         TIMESTAMPDIFF(MONTH,
                       STR_TO_DATE(CONCAT(c.cohort, '-01'), '%Y-%m-%d'),
                       STR_TO_DATE(CONCAT(m.order_month, '-01'), '%Y-%m-%d')) AS months_after
  FROM cohort c
  JOIN retail.customer_months m ON m.customer_id = c.customer_id
),
month_number AS (
  WITH RECURSIVE n AS (SELECT 1 AS month UNION ALL SELECT month + 1 FROM n WHERE month < 12)
  SELECT month FROM n
)
SELECT mn.month AS months_after,
       COUNT(DISTINCT CASE WHEN l.months_after BETWEEN 1 AND mn.month THEN l.customer_id END) AS customers_ordered_again,
       ROUND(100 * COUNT(DISTINCT CASE WHEN l.months_after BETWEEN 1 AND mn.month THEN l.customer_id END)
             / (SELECT COUNT(*) FROM cohort), 2) AS cumulative_pct_of_cohort
FROM month_number mn
CROSS JOIN later l
GROUP BY mn.month
ORDER BY mn.month;

-- New customers by first month, to show how the customer base was growing
WITH first_month AS (
  SELECT customer_id, MIN(order_month) AS cohort
  FROM retail.customer_months
  GROUP BY customer_id
)
SELECT cohort, COUNT(*) AS new_customers
FROM first_month
GROUP BY cohort
ORDER BY cohort;
