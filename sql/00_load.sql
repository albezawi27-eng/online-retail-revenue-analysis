-- 00_load.sql
-- Creates the table and loads both sheets of UCI Online Retail II into it.
-- Table: retail.online_retail_ii
--
-- Before running: convert the xlsx to two CSVs with scripts/xlsx_to_csv.py, and put the
-- full path of each CSV in the two LOAD DATA lines below. Run the client with
-- --local-infile=1 (Workbench: Edit > Preferences > SQL Editor > "Local infile" on, or
-- SET GLOBAL local_infile = 1;).
--
-- Dates are stored as text ('YYYY-MM-DD HH:MM:SS'), same convention as the Olist project,
-- so every date filter is a string comparison and no date parsing can fail silently.
-- Blank Customer ID becomes NULL: those rows are sales with no customer attached.

CREATE DATABASE IF NOT EXISTS retail;
DROP TABLE IF EXISTS retail.online_retail_ii;

CREATE TABLE retail.online_retail_ii (
  invoice_no   VARCHAR(20)   NOT NULL,   -- 'C' prefix means a cancellation
  stock_code   VARCHAR(20)   NOT NULL,
  description  VARCHAR(255)  NULL,
  quantity     INT           NOT NULL,   -- negative on cancellations and returns
  invoice_date VARCHAR(19)   NOT NULL,   -- text: 'YYYY-MM-DD HH:MM:SS'
  price        DECIMAL(10,2) NOT NULL,   -- unit price in GBP
  customer_id  VARCHAR(10)   NULL,
  country      VARCHAR(60)   NOT NULL
) ENGINE = InnoDB;

-- Sheet "Year 2009-2010" (525,461 rows)
LOAD DATA LOCAL INFILE '/path/to/data/online_retail_II_2009_2010.csv'
INTO TABLE retail.online_retail_ii
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(invoice_no, stock_code, description, @quantity, invoice_date, @price, @customer_id, country)
SET quantity    = CAST(@quantity AS SIGNED),
    price       = CAST(@price AS DECIMAL(10,2)),
    customer_id = NULLIF(TRIM(@customer_id), '');

-- Sheet "Year 2010-2011" (541,910 rows)
LOAD DATA LOCAL INFILE '/path/to/data/online_retail_II_2010_2011.csv'
INTO TABLE retail.online_retail_ii
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(invoice_no, stock_code, description, @quantity, invoice_date, @price, @customer_id, country)
SET quantity    = CAST(@quantity AS SIGNED),
    price       = CAST(@price AS DECIMAL(10,2)),
    customer_id = NULLIF(TRIM(@customer_id), '');

-- No primary key: the file contains exact duplicate lines (same invoice, product, quantity,
-- date and price), so no natural key exists. 01_checks.sql counts them. Nothing is deleted;
-- the analysis works on the rows as shipped.
ALTER TABLE retail.online_retail_ii
  ADD KEY idx_date (invoice_date),
  ADD KEY idx_customer (customer_id),
  ADD KEY idx_stock (stock_code);

-- Check: 1,067,371 rows, 2009-12-01 to 2011-12-09.
SELECT COUNT(*) AS rows_loaded,
       MIN(invoice_date) AS first_date,
       MAX(invoice_date) AS last_date
FROM retail.online_retail_ii;
