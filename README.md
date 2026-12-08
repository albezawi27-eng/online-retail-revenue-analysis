# Half of the آ£17.7M tied to a customer comes from 259 accounts. Half of what comes back is not a return.

A study of 1,067,371 transaction lines from a UK online gift retailer, December 2009 to December 2011, asking where a store's money actually comes from and what takes it back.
[online-retail-one-pager.pdf](online-retail-one-pager.pdf)

## The question

Every store owner can tell you their revenue. Almost none can tell you how many customers it took to earn it, how much of it came from accounts that bought once, or how much of the money that came back was a product being returned rather than a discount, a fee or a keying error. This project answers those four questions on two years of real transactions, in a way that can be repeated on any store's own export.

## Data

UCI Online Retail II: two years of transactions from a UK online gift retailer, 1 December 2009 to 9 December 2011. 1,067,371 lines, 53,628 invoices, 5,942 customer IDs, 5,131 stock codes and 43 countries, with cancellations and returns as negative quantities. The source file is an Excel workbook with one sheet per year; `scripts/xlsx_to_csv.py` turns it into two CSVs and `sql/00_load.sql` loads both into one MySQL 8 table, `retail.online_retail_ii`, with dates kept as text.

## Method

All analysis is SQL, in the `sql/` folder, run against the raw table with no pre-aggregation. Four definitions were fixed before measuring anything:

- **Sales line**: quantity above zero and price above zero.
- **Credit line**: an invoice whose number starts with C, with a negative quantity. The value credited back is quantity times price, sign reversed.
- **Product line**: a stock code that is not one of the 14 service and adjustment codes (postage, Amazon fees, manual adjustments, bank charges, discounts, samples, commission, carriage, test products, bad debt).
- **Customer**: the Customer ID field. 22.77% of lines and 15.40% of sales value have none, and they are reported separately rather than dropped silently.

Every relationship that looked obvious was then tested by splitting the data instead of assuming it: returns by product volume decile, by account size quintile, by country with its largest creditor removed, and by how long after the sale the credit note landed. Each SQL file opens with the number to predict before running it.

## Findings

*1. Half of the customer-attributable money comes from 259 accounts.* Of the 5,878 customers who bought at all, the top 259 (4.41%) carry 50% of the آ£17,743,429 of sales that can be attributed to a customer, and 1,353 of them carry 80%. The top 1%, 59 accounts, carry 31.94%; the top 20% carry 77.26%. The single largest account bought آ£608,821.65 over 145 invoices, 2.90% of all sales in the period. The ten largest accounts together carry 15.93%.

![Cumulative share of customer-attributable revenue by share of accounts](charts/01_customer_concentration.jpeg)

*2. Buying once is the norm in count, not in money.* 1,623 customers (27.61%) placed a single order and carry 3.20% of revenue. At the other end, 140 accounts (2.38%) placed 31 or more orders and carry 34.85%. Counted by months rather than orders, the 395 customers who bought in 13 or more different months are 6.72% of the base and 48.26% of the money.

*3. And the ones who come back do come back.* Of the 4,266 customers whose first order fell between December 2009 and November 2010, 46.67% ordered again within three months, 61.58% within six and 73.75% within twelve. The month-by-month rate does not decay: it runs between 19.7% and 25.8% every month of the year, and by month 12 it is 22.69%, higher than month 9. This is a trade supplier with a standing customer base; the same measure on the Olist marketplace in the first project came to 0.48%.

![Share of the cohort that ordered again, by months after the first order](charts/02_cohort_return.jpeg)

*4. Products are concentrated too, on their own base.* The 4,731 products split آ£20,111,937 of product sales: the top 10 carry 8.05%, the top 50 carry 19.60%, the top 20% carry 78.23%, and 282 products (5.96%) reach half. The best seller, a three-tier cake stand, took آ£344,563, 1.71% of product sales. These figures are on product lines only, a different base from the customer figures above, so the two are not ranked against each other.

*5. آ£1.53M came back, but more than half of it was never a product return.* آ£1,526,667.86 was credited on 8,291 credit notes, 7.28% of آ£20,972,968 of sales. Only 47.60% of that sits on product codes. The rest is on 14 service and adjustment codes: manual adjustments آ£423,513, Amazon fees آ£294,773, bank charges آ£36,097, postage آ£15,256, discounts آ£13,882, samples آ£6,203, commission آ£7,933. On product codes alone the credit rate is 3.61%, and آ£245,949 of that is two orders cancelled minutes after they were raised: 74,215 storage jars reversed 16 minutes later, and 80,995 paper-craft kits reversed 12 minutes later. Take those two out and product returns are 2.42%.

![What the آ£1.53M credited back actually is](charts/03_credits_split.jpeg)

*6. What does come back comes back fast, and it is spread evenly across account sizes.* Of the credited value on product codes where the same customer had bought the same product before, 46.87% lands within seven days of that sale, 21.18% within 8 to 30 days, and 1.65% after 180 days. 6.39% has no earlier sale of that product to that customer at all. Return rate stays inside a narrow band at every size: 2.38%, 2.12%, 2.30%, 2.47% and 2.86% across the five quintiles of accounts by revenue, smallest first. That is a drift of 0.74 points between the second quintile and the largest, not the multiples you would expect if the biggest accounts were where the returns come from. And returns do not simply track sales: the top decile of products by units sold credits 2.12% of its value, the bottom decile 7.34%.

![Product credit rate by account size](charts/04_returns_by_account_size.jpeg)

*7. The high country rates are one account each.* The UK is 92.12% of lines and 85.70% of product sales, crediting 3.72%; the rest of the world is 2.95%. Spain looks like 13.14%, but one account is 95% of its credits and without it Spain is 0.72%. France 5.61% becomes 1.63%, Denmark 5.93% becomes 1.21%, Sweden 2.29% becomes 0.52%, and the Netherlands' 0.67% is 96% one account. Across the eleven countries with more than آ£50,000 of product sales, the high rates are individual accounts rather than a country pattern.

## What I would do with it

Write the top twenty accounts on a wall and name the owner of each relationship: the three largest are آ£1,451,371 of sales, within آ£75,000 of every credit note in the two years put together. Report product returns, not credit notes: net out manual adjustments and fees first, or the number is half bookkeeping. Stop same-day cancel-and-reissue from reaching a returns KPI, since two of those orders are 16% of the credited value. Give the 27.61% who bought once a reason to come back: the ones who do return keep returning, at 25.81% of the cohort in month 3 and still 22.69% in month 12. And when a country looks bad, open the account list before opening a carrier dispute.

## Limits

One retailer, one country, one product category: a UK gift wholesaler selling to small shops, so the concentration here is a trade-account pattern and a consumer store will look different. There is no cost or margin data, so revenue is sales value, not profit. Credit notes carry no reason code, so "return" means value credited on a product code, and a credit note can be a return, a pricing correction or a goodwill gesture. 15.40% of sales value has no Customer ID and is excluded from every per-customer figure while staying in the totals. 34,337 lines are exact duplicates of another line and were kept, آ£432,269 of sales at stake; five bad-debt write-offs totalling آ£158,676 sit on negative prices and are outside the sales and credit definitions. December 2011 is nine days of trading. A Customer ID is a billing account, not a person, and one buyer can hold several. The country and decile splits are descriptive: they show where the credits sit, not why.

## Reproducing it

Download the dataset from UCI, then:

1. `python scripts/xlsx_to_csv.py online_retail_II.xlsx data/` writes one CSV per sheet.
2. Put those two paths into `sql/00_load.sql` and run it with local infile enabled.
3. Run the files in `sql/` in order. Each one is standalone and names its table.

## Data and licence

Data: Chen, D. (2012). Online Retail II [Dataset]. UCI Machine Learning Repository. https://doi.org/10.24432/C5CG6D. Licensed CC BY 4.0, which allows commercial use with attribution; the attribution above and in the one-pager is that credit. No raw rows are redistributed here: the repository holds the load script, the SQL, the charts and the write-up.
