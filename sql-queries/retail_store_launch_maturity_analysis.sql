/*Q23. Store Launch and Maturity Analysis	
Analyze how stores perform over their observed sales history.
•	Determine each store's first observed sales date.
•	Calculate sales during its first 30, 60, and 90 days.
•	Compare early performance with its later monthly averages.
•	Rank stores by early performance relative to their peers.
Technical constraint: Use the first observed date as a proxy for the beginning of available data, 
not as a confirmed store opening date. Handle stores with insufficient history for a full 90-day window.*/

with store_first_observed_date as (
select 
	store_nbr,
	min(date) as first_observed_sale,
	max(date) as last_observed_sale
from train
group by store_nbr
)
,
store_daily_sales as (
select 
	store_nbr,
	date,
	sum(sales) as daily_sales
from train
group by store_nbr,date
)
,
store_age_metrics as (
select 
	sfod.store_nbr,
	sum(sds.daily_sales) filter (where sds.date<sfod.first_observed_sale+interval '30 days') as sales_30_days,
	sum(sds.daily_sales) filter (where sds.date<sfod.first_observed_sale+interval '60 days') as sales_60_days,
	sum(sds.daily_sales) filter (where sds.date<sfod.first_observed_sale+interval '90 days') as sales_90_days
from store_first_observed_date as sfod
join store_daily_sales as sds
on sfod.store_nbr=sds.store_nbr
group by sfod.store_nbr,sfod.first_observed_sale
)
,
store_history_metrics as (
select 
	store_nbr,
	last_observed_sale-first_observed_sale as total_sales_days
from store_first_observed_date
)
,
store_maturity_metrics as (
select 
	sag.store_nbr,
case when	shm.total_sales_days>=30 then sag.sales_30_days else null end as sum_30_days,
case when	shm.total_sales_days>=60 then sag.sales_60_days else null end as sum_60_days,
case when	shm.total_sales_days>=90 then sag.sales_90_days else null end as sum_90_days
from store_age_metrics as sag
join store_history_metrics as shm
on sag.store_nbr=shm.store_nbr
)
,
store_later_monthly_sales as(
select 
	sfod.store_nbr,
	date_trunc('month',  sds.date) as month,
	sum(daily_sales) filter (where  sds.date>first_observed_sale+interval '90 days')as monthly_sales_after_90
from store_daily_sales as sds
join store_first_observed_date as sfod
on sds.store_nbr=sfod.store_nbr
group by sfod.store_nbr,date_trunc('month', sds.date)
)
,
store_later_performance as (
select 
	store_nbr,
	avg(monthly_sales_after_90) as monthly_avg_after_90
from store_later_monthly_sales
group by store_nbr
)
,
store_early_later_comparison as (
select 
	smm.store_nbr,
	smm.sum_30_days-slp.monthly_avg_after_90 as monthly_comparison_30,
	smm.sum_60_days/2-slp.monthly_avg_after_90 as monthly_comparison_60,
	smm.sum_90_days/3-slp.monthly_avg_after_90 as monthly_comparison_90
from store_maturity_metrics as smm
join store_later_performance as slp
on smm.store_nbr=slp.store_nbr
)
,
store_early_performance_ranking as (
select 
	store_nbr,
	rank() over (order by monthly_comparison_30 desc nulls last) as ranking_30,
	monthly_comparison_30,
	rank() over (order by monthly_comparison_60 desc nulls last) as ranking_60,
	monthly_comparison_60,
	rank() over (order by monthly_comparison_90 desc nulls last) as ranking_90,
	monthly_comparison_90
from store_early_later_comparison
)

select store_nbr,ranking_30,monthly_comparison_30,ranking_60,monthly_comparison_60,ranking_90,monthly_comparison_90
from store_early_performance_ranking;
