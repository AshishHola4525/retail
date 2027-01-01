/*Q8. Monthly Sales Momentum
Management wants to see which stores are gaining or losing momentum.
•	Calculate monthly sales by store.
•	Compare current-month sales with previous-month sales.
•	Calculate absolute growth, percentage growth, and a running cumulative sales total.
•	Identify stores with declining sales for two consecutive monthly comparisons.
Technical constraint: Aggregate to store-month first. Make sure missing calendar months 
don't cause the previous observed month to be mistaken for the previous calendar month.*/


with store_monthly_sales as (select store_nbr, date_trunc('month',date)::date as month, sum(sales) as total_sales
from train
group by store_nbr, month)
,
monthly_calendar as (select x.store_nbr,  generate_series(x.starting_date,x.lastest_date, interval '1 month') as all_months
from
(select store_nbr, date_trunc('month',max(date))::date as  lastest_date,
date_trunc('month',min(date))::date  as starting_date from train group by store_nbr)x)
,
complete_monthly_sales as (select mc.store_nbr,mc.all_months,coalesce(tms.total_sales,0) as total_sales
from monthly_calendar as mc
left join store_monthly_sales as tms
on mc.store_nbr=tms.store_nbr and mc.all_months=tms.month)
,
monthly_sales_changes as (select store_nbr,all_months,total_sales,
lag(total_sales) over (partition by store_nbr order by all_months) as previous_total_sales
from complete_monthly_sales)
,
monthly_growth_metrics as (
select x.store_nbr,x.all_months,x.total_sales,x.previous_total_sales,x.absolute_growth,
x.absolute_growth*100.0/nullif(x.previous_total_sales,0) as percentage_growth
from
(select store_nbr,all_months,total_sales,previous_total_sales,
(total_sales-previous_total_sales) as absolute_growth
from monthly_sales_changes)x)
,
monthly_cumulative_sales as (
select store_nbr,all_months,total_sales,previous_total_sales,absolute_growth,percentage_growth,
sum(total_sales) over (partition by store_nbr order by all_months) as monthly_sales
from monthly_growth_metrics)
,
monthly_decline_flags as (select store_nbr,all_months,total_sales,previous_total_sales,absolute_growth,percentage_growth,monthly_sales,
case when absolute_growth<0 then 1 else 0 end as flagging
from monthly_cumulative_sales)
,
consecutive_declines as (select store_nbr,all_months,total_sales,previous_total_sales,absolute_growth,percentage_growth,monthly_sales,flagging,
lag(flagging)over (partition by store_nbr order by all_months) as previous_flag
from monthly_decline_flags)


select store_nbr,all_months,coalesce(total_sales,0),previous_total_sales,absolute_growth,percentage_growth,monthly_sales
from consecutive_declines
where flagging=1 and previous_flag=1;







