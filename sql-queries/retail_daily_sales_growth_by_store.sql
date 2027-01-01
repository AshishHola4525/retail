/*Q6. Daily Sales Growth by Store
Identify stores experiencing sharp sales increases or declines.
•	Calculate total sales for each store and date.
•	Display previous day's sales, absolute change, and percentage change.
•	Rank the largest increases and declines per store.
Technical constraint: Use LAG() partitioned by store and ordered by date. Handle zero previous-day sales
and distinguish calendar-day changes from changes between observed records.*/


with store_dates as (select s.store_nbr, d.date::date as date 
from (select distinct store_nbr from train) as s
cross join generate_series((select min(date) from train), (select max(date) from train), interval '1 day') d(date))
,
daily_store_sales as (select sd.store_nbr, sd.date, COALESCE(SUM(t.sales), 0) as total_sales_date
from store_dates as sd
left join train as t
on sd.store_nbr=t.store_nbr  and sd.date=t.date
group by sd.store_nbr,sd.date)
,
daily_sales_changes as (select store_nbr,date,total_sales_date,
lag(total_sales_date) over (partition by store_nbr order by date) as previous_total_sales_date
from daily_store_sales)
,
sales_change_metrics as (
select x.store_nbr,x.date,x.total_sales_date,x.previous_total_sales_date,x.absolute_change, 
(x.absolute_change*100.0)/nullif(x.previous_total_sales_date,0) as percentage_change
from(select store_nbr, date,total_sales_date,previous_total_sales_date,total_sales_date-previous_total_sales_date as absolute_change 
from daily_sales_changes)x)
,
sales_change_ranking as (select store_nbr,date,
rank() over(partition by store_nbr order by absolute_change nulls last) as decreasing_ranking,
rank() over(partition by store_nbr order by absolute_change desc nulls last) as increasing_ranking
from sales_change_metrics
)


select scr.decreasing_ranking,scr.increasing_ranking,scr.store_nbr,scr.date,
scm.total_sales_date,scm.previous_total_sales_date,scm.absolute_change,scm.percentage_change
from sales_change_ranking as scr
join sales_change_metrics as scm
on scr.store_nbr=scm.store_nbr and scr.date=scm.date;



















