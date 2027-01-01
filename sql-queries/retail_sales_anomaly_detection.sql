/*Q22. Sales Anomaly Detection
Identify unusually high or low daily sales.
•	Calculate daily sales per store.
•	Calculate a rolling 28-day average and standard deviation.
•	Flag days whose sales are more than two standard deviations away from the rolling mean.
•	Return the anomaly date, actual sales, rolling mean, and deviation score.
Technical constraint: Use a rolling window based on calendar dates.
Decide whether the current day is included in the baseline; including it can weaken anomaly detection.*/


with daily_store_sales as (
select 
	store_nbr,
	date,
	sum(sales) as daily_sales
from train
group by store_nbr,date
)
,
store_calendar as (
select 
	generate_series(min(date),max(date),interval '1 day') as complete_calender
from train
)
,
complete_daily_sale as(
select 
	s.store_nbr,
	sc.complete_calender
from (select distinct store_nbr from daily_store_sales) as s
cross join store_calendar as sc
)
,
complete_daily_sales as (
select 
	cds.store_nbr,
	cds.complete_calender,
	coalesce(dss.daily_sales,0) as daily_sales
from complete_daily_sale as cds
left join daily_store_sales as dss
on cds.store_nbr=dss.store_nbr and cds.complete_calender=dss.date
)
,
rolling_sales_metrics as (
select
	store_nbr,
	complete_calender,
	avg(daily_sales) over (partition by store_nbr order by complete_calender rows between 28 preceding and 1 preceding) as rolling_avg,
	stddev(daily_sales) over (partition by store_nbr order by complete_calender rows between 28 preceding and 1 preceding ) as rolling_stddev
from complete_daily_sales
)
,
sales_anomaly_scores as (
select 
	rsm.store_nbr,
	rsm.complete_calender,
	(cds.daily_sales-rsm.rolling_avg)/nullif(rsm.rolling_stddev,0) as anomaly_score
from rolling_sales_metrics as rsm
join complete_daily_sales as cds
on rsm.store_nbr=cds.store_nbr and rsm.complete_calender=cds.complete_calender
)
,
sales_anomalies as (
select 
	store_nbr,
	complete_calender,
	anomaly_score
from sales_anomaly_scores
where anomaly_score>2 or anomaly_score<-2
)


select 
	sa.store_nbr,
	sa.complete_calender,
	sa.anomaly_score,
	rsm.rolling_avg,
	rsm.rolling_stddev,
	cds.daily_sales
from sales_anomalies as sa
join rolling_sales_metrics as rsm
on sa.store_nbr=rsm.store_nbr and sa.complete_calender=rsm.complete_calender
join complete_daily_sales as cds
on sa.store_nbr=cds.store_nbr and sa.complete_calender=cds.complete_calender
;
