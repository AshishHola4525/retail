/*Q3. Store-Day Sales vs. Transactions
Management wants to understand whether high-transaction days also generate high sales.
•	Calculate total daily sales per store.
•	Join to the store's daily transaction count.
•	Calculate sales per transaction.
•	Identify the top and bottom store-days by sales per transaction.
Technical constraint: Aggregate train to (date, store_nbr) before joining transactions. Handle zero or missing transaction counts safely.*/


with daily_store_sales as (select store_nbr, date, sum(sales) as daily_sales
from train
group by store_nbr, date)
,
daily_transactions as (select store_nbr, sum(transactions) as daily_transactions, date
from transactions
group by store_nbr, date)
,
store_day_metrics as (select dss.store_nbr, dss.date, dss.daily_sales,dt.daily_transactions,
(dss.daily_sales*1.0/nullif(dt.daily_transactions,0)) as sales_per_transaction
from daily_store_sales as dss
left join daily_transactions as dt
on dss.store_nbr=dt.store_nbr and  dss.date=dt.date)

select rank() over (order by sales_per_transaction desc) as top_rank,
rank() over (order by sales_per_transaction) as bottom_rank,
store_nbr,date,daily_sales,daily_transactions,sales_per_transaction
from store_day_metrics;























