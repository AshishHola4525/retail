/*Q27. Executive Retail KPI Dashboard
Produce one consolidated report for a selected reporting period containing:
•	Total sales and growth versus the previous comparable period.
•	Total transactions and sales per transaction.
•	Best-performing store and product family.
•	Promotion exposure and average sales lift.
•	Sales on event days versus ordinary days.
•	Average oil price, where available.
Technical constraint: Build separate CTEs for each metric's natural grain before joining them. 
Define all denominators and comparison periods explicitly.*/

with reporting_period as (
select 
	max(date)::date as end_date,
	(max(date)::date-interval '29 days')::date as start_date,
	(max(date)::date-interval '30 days')::date as previous_end_date,
	(max(date)::date-interval '59 days')::date as previous_start_date
from train
)
,
company_sales_metrics as (
select 
	x.total_sales_reporting_period,
	x.total_sales_previous_reporting_period,
	x.total_sales_reporting_period-x.total_sales_previous_reporting_period as absolute_change,
	(x.total_sales_reporting_period-x.total_sales_previous_reporting_period)*100.0/nullif(x.total_sales_previous_reporting_period,0) as percentage_change
from
(select 
	sum(t.sales) filter (where t.date between rp.start_date and rp.end_date) as total_sales_reporting_period,
	sum(t.sales) filter (where t.date between rp.previous_start_date and rp.previous_end_date) as total_sales_previous_reporting_period
from reporting_period as rp
cross join train as t
where t.date between rp.previous_start_date and rp.end_date)x
)
,
transaction_metrics as (
select 
	y.total_transactions,
	csm.total_sales_reporting_period/nullif(y.total_transactions,0) as sales_per_transaction
from company_sales_metrics as csm
cross join
(select 
	sum(t.transactions) as total_transactions
from reporting_period as rp
cross join transactions as t
where t.date between rp.start_date and rp.end_date)y
)
,
best_store as (
select
	xx.store_nbr,
	xx.total_sales,
	xx.ranking
from
(select 
	x.store_nbr,
	x.total_sales,
	row_number() over (order by x.total_sales desc nulls last) as ranking
from
(select 
	t.store_nbr,
	sum(t.sales) as total_sales
from train as t
cross join reporting_period as rp
where t.date between rp.start_date and rp.end_date
group by t.store_nbr)x)xx
where xx.ranking=1
)
,
best_product_family as (
select
	xx.family,
	xx.total_sales,
	xx.ranking
from
(select 
	x.family,
	x.total_sales,
	row_number() over (order by x.total_sales desc nulls last) as ranking
from
(select 
	t.family,
	sum(t.sales) as total_sales
from train as t
cross join reporting_period as rp
where t.date between rp.start_date and rp.end_date
group by t.family)x)xx
where xx.ranking=1
)
,
promotion_metrics as (
select 
	x.promotion_count,
	x.avg_promotion_sales,
	x.avg_nopromotion_sales,
	x.promotion_count*100.0/nullif(x.total_count,0) as percentage_obs,
	(x.avg_promotion_sales-x.avg_nopromotion_sales)*100.0/nullif(x.avg_nopromotion_sales,0) as percentage_sales_lift
from
(select 
	count(*) filter (where t.onpromotion>0) as promotion_count,
	count(*) as total_count,
	avg(t.sales) filter (where t.onpromotion>0) as avg_promotion_sales,
	avg(t.sales) filter (where t.onpromotion=0) as avg_nopromotion_sales
from train as t
cross join reporting_period as rp
where t.date between rp.start_date and rp.end_date)x
)
,
event_day_metrics as (
select
    x.total_sales_event_days,
    x.total_sales_ordinary_days,
    x.avg_sales_event_days,
    x.avg_sales_ordinary_days,
    (x.avg_sales_event_days - x.avg_sales_ordinary_days) * 100.0 /
    nullif(x.avg_sales_ordinary_days, 0) as percentage_difference
from
(select
    sum(ds.daily_sales) filter (where ds.is_event_day = 1) as total_sales_event_days,
    sum(ds.daily_sales) filter (where ds.is_event_day = 0) as total_sales_ordinary_days,
    avg(ds.daily_sales) filter (where ds.is_event_day = 1) as avg_sales_event_days,
    avg(ds.daily_sales) filter (where ds.is_event_day = 0) as avg_sales_ordinary_days
from
(select
    t.date,
    sum(t.sales) as daily_sales,
    case when ed.date is not null then 1 else 0 end as is_event_day
from train as t
cross join reporting_period as rp
left join
    (select distinct date
     from holidays_events
     where lower(type) in ('holiday', 'event')) ed
on t.date = ed.date
where t.date between rp.start_date and rp.end_date
group by t.date, ed.date) ds
)x
)
,
oil_metrics as (
select
	avg(o.dcoilwtico) as avg_oil_price
from oil as o
cross join reporting_period as rp
where o.date between rp.start_date and rp.end_date
)
select
	csm.total_sales_reporting_period,
	csm.total_sales_previous_reporting_period,
	csm.absolute_change,
	csm.percentage_change,
	tm.total_transactions,
	tm.sales_per_transaction,
	bs.store_nbr as best_store_nbr,
	bs.total_sales as best_store_sales,
	bpf.family as best_product_family,
	bpf.total_sales as best_product_family_sales,
	pm.promotion_count,
	pm.percentage_obs as promotion_exposure_pct,
	pm.avg_promotion_sales,
	pm.avg_nopromotion_sales,
	pm.percentage_sales_lift,
	edm.total_sales_event_days,
	edm.total_sales_ordinary_days,
	edm.avg_sales_event_days,
	edm.avg_sales_ordinary_days,
	edm.percentage_difference as event_vs_ordinary_pct_diff,
	om.avg_oil_price
from company_sales_metrics as csm
cross join transaction_metrics as tm
cross join best_store as bs
cross join best_product_family as bpf
cross join promotion_metrics as pm
cross join event_day_metrics as edm
cross join oil_metrics as om;


























