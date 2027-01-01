
/*Q25. Forecast Baseline Preparation
Prepare a dataset suitable for basic sales forecasting.
•	Generate a complete daily date series for each store and product family.
•	Include zero-sales dates where appropriate.
•	Calculate lagged sales for the previous 1, 7, and 28 days.
•	Calculate rolling 7-day and 28-day averages.
•	Include weekday, month, holiday, promotion, and oil-price features where available.
Technical constraint: Avoid leakage from future data. Use only information that would have 
been available at the forecast date, and distinguish genuine zero sales from missing or unobserved data.*/


with daily_calendar as (
select 
	generate_series(min(date),max(date), interval '1 day') as date
from train
)
,
store_family_combinations as (
select 
	distinct store_nbr,
	family
from train
)
,
complete_store_family_calendar as (
select 
	sfc.store_nbr,
	sfc.family,
	dc.date
from store_family_combinations as sfc
cross join daily_calendar as dc
)
,
daily_store_family_sales as (
select 
	csfc.store_nbr,
	csfc.family,
	csfc.date,
	sum(t.sales) as total_daily_sales,
case
when t.id is not null then 'observed'
when t.id is null then 'not-observed'
end as indicator
from complete_store_family_calendar as csfc
left join train as t
on csfc.store_nbr=t.store_nbr and csfc.family=t.family and csfc.date=t.date
group by csfc.store_nbr,csfc.family,csfc.date,t.id
)
,
daily_sales_features as (
select
	store_nbr,
	family,
	date,
	total_daily_sales,
	indicator
from daily_store_family_sales
)
,
sales_lag_features as (
select 
	store_nbr,
	family,
	date,
	total_daily_sales,
	indicator,
	lag(total_daily_sales) over (partition by store_nbr, family order by date) as sales_1_day_ago,
	lag(total_daily_sales,7) over (partition by store_nbr, family order by date ) as sales_7_day_ago,
	lag(total_daily_sales,28) over (partition by store_nbr, family order by date ) as sales_28_day_ago
from daily_sales_features
)
,
rolling_sales_features as (
select 
	store_nbr,
	family,
	date,
	indicator,
	avg(total_daily_sales) over (partition by store_nbr,family order by date rows between 7 preceding and 1 preceding) as avg_7_days,
	avg(total_daily_sales) over (partition by store_nbr,family order by date rows between 28 preceding and 1 preceding) as avg_28_days
from daily_sales_features
)
,
calendar_features as (
select 
	date,
	extract(isodow from date)::int as weekly_num,
	extract(month from date)::int as monthly_num
from daily_calendar
)
,
holiday_features as (
select 
	date,
	max(case 
		when lower(type) in ('holiday', 'event') then 1
		else 0
	end) as indicator
from holidays_events
group by date
)
,
promotion_features as (
select 
	store_nbr,
	family,
	date,
max(case
when onpromotion > 0 then 1
when onpromotion = 0 then 0
end) as indicator
from train
group by store_nbr,family,date
)
,
oil_price_features as (
select 
	dc.date,
	lag(avg(o.dcoilwtico)) over (order by dc.date) as prev_day_avg_price
from daily_calendar as dc
left join oil as o
on dc.date=o.date
group by dc.date
)
,
final_forecast_features as (
select 
	dsf.store_nbr,
	dsf.family,
	dsf.date,
	dsf.total_daily_sales,
	dsf.indicator as sales_indicator,
	slf.sales_1_day_ago,
	slf.sales_7_day_ago,
	slf.sales_28_day_ago,
	rsf.avg_7_days,
	rsf.avg_28_days,
	cf.weekly_num,
	cf.monthly_num,
	coalesce(hf.indicator, 0) as holiday_indicator,
	pf.indicator as promotion_indicator,
	opf.prev_day_avg_price
from daily_sales_features as dsf
left join sales_lag_features as slf
on dsf.store_nbr=slf.store_nbr and dsf.family=slf.family and dsf.date=slf.date
left join rolling_sales_features as rsf
on dsf.store_nbr=rsf.store_nbr and dsf.family=rsf.family and dsf.date=rsf.date
left join calendar_features as cf
on dsf.date=cf.date
left join holiday_features as hf
on dsf.date=hf.date
left join promotion_features as pf
on dsf.store_nbr=pf.store_nbr and dsf.family=pf.family and dsf.date=pf.date
left join oil_price_features as opf
on dsf.date=opf.date
)
select *
from final_forecast_features
order by store_nbr, family, date;
