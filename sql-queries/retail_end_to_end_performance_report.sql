/*Q30. End-to-End Retail Performance Report
Build a reusable reporting query for a selected month.
Include:
•	Company sales and month-over-month growth.
•	Store rankings and store-type comparisons.
•	Product family performance and mix shifts.
•	Promotion performance.
•	Holiday/event comparisons.
•	Transaction efficiency.
•	Sales anomalies.
•	Data-quality warnings.
Technical constraint: Organize the query into clear CTEs, each with a defined grain and purpose.
Avoid fan-out, calendar gaps, ambiguous denominators, and data leakage from future dates.*/


with reporting_period as (
select 
	start_date,
	end_date,
	start_date - interval '1 day' as previous_end_date,
	start_date - interval '30 day' as previous_start_date
from
(select 
	'2014-04-13'::date as start_date,
	'2014-05-12'::date as end_date
) x
),
company_sales_metrics as (
select 
	x.current_total_company_sales,
	x.previous_total_company_sales,
	(x.current_total_company_sales - x.previous_total_company_sales) * 100.0 / nullif(x.previous_total_company_sales, 0) as growth_percentage,
	x.current_total_company_sales - x.previous_total_company_sales as absolute_change
from
(select 
	sum(t.sales) filter (where t.date between rp.start_date and rp.end_date) as current_total_company_sales,
	sum(t.sales) filter (where t.date between rp.previous_start_date and rp.previous_end_date) as previous_total_company_sales
from train as t
cross join reporting_period rp
having count(distinct t.date) filter (where t.date between rp.start_date and rp.end_date) = 30
   and count(distinct t.date) filter (where t.date between rp.previous_start_date and rp.previous_end_date) = 30
) x
),
store_monthly_metrics as (
select 
	x.store_nbr,
	x.current_total_store_sales,
	x.previous_total_store_sales,
	x.current_total_store_sales / 30.0 as current_avg_sales,
	x.previous_total_store_sales / 30.0 as previous_avg_sales
from
(select 
	t.store_nbr,
	sum(t.sales) filter (where t.date between rp.start_date and rp.end_date) as current_total_store_sales,
	sum(t.sales) filter (where t.date between rp.previous_start_date and rp.previous_end_date) as previous_total_store_sales
from train as t
cross join reporting_period rp
group by t.store_nbr
having count(distinct t.date) filter (where t.date between rp.start_date and rp.end_date) = 30
   and count(distinct t.date) filter (where t.date between rp.previous_start_date and rp.previous_end_date) = 30
) x
),
store_sales_ranking as (
select 
	x.store_nbr,
	x.type,
	x.current_sales_ranking,
	x.previous_sales_ranking,
	x.previous_sales_ranking - x.current_sales_ranking as rank_difference
from
(select 
	smm.store_nbr,
	s.type,
	rank() over (order by smm.current_total_store_sales desc, smm.store_nbr asc) as current_sales_ranking,
	rank() over (order by smm.previous_total_store_sales desc, smm.store_nbr asc) as previous_sales_ranking
from store_monthly_metrics as smm
join stores as s
on smm.store_nbr = s.store_nbr
) x
),
store_type_benchmark as (
select 
    s.type,
    avg(smm.current_total_store_sales) as current_avg_store_sales,
    avg(smm.previous_total_store_sales) as previous_avg_store_sales,
    avg(smm.current_avg_sales) as current_avg_daily_sales,
    avg(smm.previous_avg_sales) as previous_avg_daily_sales
from stores as s
join store_monthly_metrics as smm
on s.store_nbr = smm.store_nbr
group by s.type
),
product_family_metrics as (
select 
	xx.family,
	xx.current_total_family_sales,
	xx.previous_total_family_sales,
	xx.percentage_growth,
	xx.share_current_period,
	xx.share_previous_period,
	xx.share_current_period - xx.share_previous_period as mix_change
from
(select 
	x.family,
	x.current_total_family_sales,
	x.previous_total_family_sales,
	(x.current_total_family_sales - x.previous_total_family_sales) * 100.0 / nullif(x.previous_total_family_sales, 0) as percentage_growth,
	x.current_total_family_sales * 100.0 / nullif(x.current_total_company_sales, 0) as share_current_period,
	x.previous_total_family_sales * 100.0 / nullif(x.previous_total_company_sales, 0) as share_previous_period
from
(select
	t.family,
	sum(t.sales) filter (where t.date between rp.start_date and rp.end_date) as current_total_family_sales,
	sum(t.sales) filter (where t.date between rp.previous_start_date and rp.previous_end_date) as previous_total_family_sales,
	csm.current_total_company_sales as current_total_company_sales,
	csm.previous_total_company_sales as previous_total_company_sales
from train as t
cross join reporting_period as rp
cross join company_sales_metrics as csm
group by t.family, csm.current_total_company_sales, csm.previous_total_company_sales
) x
) xx
),
promotion_metrics as (
select 
	xx.promoted_total_sales,
	xx.no_promoted_total_sales,
	xx.promoted_total_count,
	xx.no_promoted_total_count,
	xx.avg_promoted_sales,
	xx.avg_no_promoted_sales,
	(xx.avg_promoted_sales - xx.avg_no_promoted_sales) * 100.0 / nullif(xx.avg_no_promoted_sales, 0) as percentage_difference
from
(select 
	x.promoted_total_sales,
	x.no_promoted_total_sales,
	x.promoted_total_count,
	x.no_promoted_total_count,
	x.promoted_total_sales / nullif(x.promoted_total_count::numeric, 0) as avg_promoted_sales,
	x.no_promoted_total_sales / nullif(x.no_promoted_total_count::numeric, 0) as avg_no_promoted_sales
from
(select 
	sum(t.sales) filter (where t.onpromotion > 0) as promoted_total_sales,
	sum(t.sales) filter (where t.onpromotion = 0) as no_promoted_total_sales,
	count(*) filter (where t.onpromotion > 0) as promoted_total_count,
	count(*) filter (where t.onpromotion = 0) as no_promoted_total_count
from train as t
cross join reporting_period as rp
where t.date between rp.start_date and rp.end_date
) x
) xx
),
event_impact_metrics as (
select 
	xx.event_days_sales,
	xx.ordinary_days_sales,
	xx.event_days_count,
	xx.ordinary_days_count,
	xx.avg_event_daily_sales,
	xx.avg_ordinary_daily_sales,
	(xx.avg_event_daily_sales - xx.avg_ordinary_daily_sales) * 100.0 / nullif(xx.avg_ordinary_daily_sales, 0) as percentage_difference
from
(select 
	x.event_days_sales,
	x.ordinary_days_sales,
	x.event_days_count,
	x.ordinary_days_count,
	x.event_days_sales / nullif(x.event_days_count::numeric, 0) as avg_event_daily_sales,
	x.ordinary_days_sales / nullif(x.ordinary_days_count::numeric, 0) as avg_ordinary_daily_sales
from (
select 
	sum(t.sales) filter (where he.date is not null) as event_days_sales,
	sum(t.sales) filter (where he.date is null) as ordinary_days_sales,
	count(distinct t.date) filter (where he.date is not null) as event_days_count,
	count(distinct t.date) filter (where he.date is null) as ordinary_days_count
from train as t
cross join reporting_period as rp
left join (
select
	distinct date
from holidays_events
where lower(type) in ('holiday', 'event')
) as he
on t.date = he.date
where t.date between rp.start_date and rp.end_date
) x
) xx
),
transaction_efficiency_metrics as (
select 
    xx.store_nbr,
    xx.current_total_transactions,
    xx.previous_total_transactions,
    xx.sales_per_current_transactions,
    xx.sales_per_previous_transactions,
    (xx.sales_per_current_transactions - xx.sales_per_previous_transactions) * 100.0 / nullif(xx.sales_per_previous_transactions, 0) as percentage_change
from
(select
    x.store_nbr,
    x.current_total_transactions,
    x.previous_total_transactions,
    x.current_total_store_sales / nullif(x.current_total_transactions::numeric, 0) as sales_per_current_transactions,
    x.previous_total_store_sales / nullif(x.previous_total_transactions::numeric, 0) as sales_per_previous_transactions
from
(select 
    t.store_nbr,
    sum(t.transactions) filter (where t.date between rp.start_date and rp.end_date) as current_total_transactions,
    sum(t.transactions) filter (where t.date between rp.previous_start_date and rp.previous_end_date) as previous_total_transactions,
    smm.current_total_store_sales,
    smm.previous_total_store_sales
from transactions as t
cross join reporting_period as rp
join store_monthly_metrics as smm
on t.store_nbr = smm.store_nbr
group by t.store_nbr, smm.current_total_store_sales, smm.previous_total_store_sales
) x
) xx
)
,
daily_store_sales as (
select 
	t.store_nbr,
	t.date,
	sum(t.sales) as daily_sales
from train as t
cross join reporting_period as rp
where t.date between (rp.start_date - interval '28 day') and rp.end_date
group by t.store_nbr, t.date
)
,
store_baseline_stats as (
select 
	dss.store_nbr,
	avg(dss.daily_sales) as baseline_avg,
	stddev_samp(dss.daily_sales) as baseline_stddev
from daily_store_sales as dss
cross join reporting_period as rp
where dss.date between (rp.start_date - interval '28 day') and (rp.start_date - interval '1 day')
group by dss.store_nbr
)
,
store_daily_z_scores as (
select 
	dss.store_nbr,
	dss.date,
	dss.daily_sales,
	(dss.daily_sales - sbs.baseline_avg) / nullif(sbs.baseline_stddev, 0) as anomaly_score
from daily_store_sales as dss
join store_baseline_stats as sbs
on dss.store_nbr = sbs.store_nbr
cross join reporting_period as rp
where dss.date between rp.start_date and rp.end_date
)
,
store_anomaly_metrics as (
select 
	store_nbr,
	count(*) filter (where abs(anomaly_score) > 2) as flagged_anomaly_days,
	count(*) as total_days_analyzed,
	max(anomaly_score) filter (where anomaly_score > 0) as highest_positive_anomaly_score,
	min(anomaly_score) filter (where anomaly_score < 0) as lowest_negative_anomaly_score
from store_daily_z_scores
group by store_nbr
)
,
data_quality_metrics as (
    select 
        (
            select count(*)
            from (
                select t.date, t.store_nbr
                from transactions as t
                cross join reporting_period as rp
                where t.date between rp.start_date and rp.end_date
                group by t.date, t.store_nbr
                having count(*) > 1
            ) dup_tx
        ) as duplicate_transaction_records,
        (
            select count(*)
            from train as t
            cross join reporting_period as rp
            where t.date between rp.start_date and rp.end_date
              and t.sales < 0
        ) as negative_sales_records,
        (
            select count(*)
            from train as t
            cross join reporting_period as rp
            where t.date between rp.start_date and rp.end_date
              and t.onpromotion < 0
        ) as negative_promotion_records,
        (
            select count(*)
            from train as t
            cross join reporting_period as rp
            where t.date between rp.start_date and rp.end_date
              and not exists (
                  select 1
                  from stores as s
                  where s.store_nbr = t.store_nbr
              )
        ) as orphan_store_sales_records
)




















