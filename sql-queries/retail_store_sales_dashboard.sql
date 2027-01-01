/*Level 1: Sales Grain, Joins & Fan-Out Prevention
Focus: understanding what one row represents, combining tables safely, and avoiding inflated sales or transaction counts.
Q1. Store Sales Performance Dashboard
Management wants a performance report for every store.
•	Total sales, number of distinct selling dates, average daily sales, and number of product families sold.
•	Total transactions from the transactions table.
•	Average transactions per active transaction day.
•	Rank stores by total sales.
Technical constraint: Aggregate train and transactions separately by store_nbr before joining.
A store's 33 product-family rows per date must not multiply its transaction counts.*/


with sales_metrics1 as (
select store_nbr,date,sum(sales) as ttl_sal
from train
group by store_nbr,date)
,
sales_metrics2 as (select store_nbr,
sum(ttl_sal) as total_sales,
avg(ttl_sal) as avg_daily_sales,
count(distinct date) as selling_dates
from sales_metrics1
group by store_nbr
) 
,
sales_metrics3 as (select store_nbr, count(distinct family) as product_families_sold
from train
group by store_nbr)
,
transaction_metrics as (select store_nbr, 
sum(transactions) as total_transactions,
avg(transactions) as avg_transactions_per_day
from transactions
group by store_nbr)
,
combined as (select s.store_nbr, s.city, s.state, s.type,
sm2.total_sales,sm2.avg_daily_sales,sm2.selling_dates,
sm3.product_families_sold,
tm.total_transactions,tm.avg_transactions_per_day
from stores as s
join sales_metrics2 as sm2
on s.store_nbr=sm2.store_nbr
join sales_metrics3 as sm3
on s.store_nbr=sm3.store_nbr
join transaction_metrics as tm
on s.store_nbr=tm.store_nbr
)

select store_nbr, city, state, type,
total_sales,avg_daily_sales,selling_dates,
product_families_sold,
total_transactions,avg_transactions_per_day,
rank() over( order by total_sales desc)
from combined;


























