/*Q29. Comparable-Period Store Benchmarking
Management wants a fair comparison of stores over time.
•	Compare sales over equivalent weekday-aligned periods.
•	Calculate growth for each store and product family.
•	Identify stores growing faster or slower than their store-type benchmark.
•	Flag cases where growth is driven by only a small number of product families.
Technical constraint: Align comparison periods consistently and avoid comparing unequal date coverage.
Keep store-level and family-level benchmarks separate.*/


with comparison_periods as (
select 
	max(date) as current_end_peroid,
	(max(date)- interval '27 days')::date as current_start_period,
	(max(date)- interval '28 days')::date as pervious_end_period,
	(max(date)- interval '55 days')::date as previous_start_period
from train
)
,
store_period_sales as (
select 
	t.store_nbr,
	sum(t.sales) filter (where t.date between cp.current_start_period and cp.current_end_peroid)as total_current_sales,
	sum(t.sales) filter (where t.date between cp.previous_start_period and cp.pervious_end_period)as total_previous_sales
from train as t
cross join comparison_periods as cp
group by t.store_nbr
having count(distinct date) filter (where t.date between cp.current_start_period and cp.current_end_peroid)=28 and
count(distinct date) filter (where t.date between cp.previous_start_period and cp.pervious_end_period)=28
)
,
store_growth_percentage as(
select 
	store_nbr,
	total_current_sales,
	total_previous_sales,
	(total_current_sales-total_previous_sales)*100.0/nullif(total_previous_sales,0) as growth_percentage
from store_period_sales
)
,
store_type_benchmark as (
select 
	s.type,
	avg(sgp.growth_percentage) filter(where sgp.growth_percentage is not null) as avg_growth_percentage
from store_growth_percentage as sgp
join stores as s 
on sgp.store_nbr=s.store_nbr
group by s.type
)
,
store_benchmark_comparison as (
select 
	sgp.store_nbr,
	stb.type,
	sgp.growth_percentage as individual_growth_percentage,
	stb.avg_growth_percentage,
	sgp.growth_percentage-stb.avg_growth_percentage as difference_after_comparision
from store_type_benchmark as stb
join stores as s
on stb.type=s.type
join store_growth_percentage as sgp
on sgp.store_nbr=s.store_nbr
)
,
store_growth_classification as (
select 
	store_nbr,
case 
when difference_after_comparision>0 then 'faster'
when difference_after_comparision<0 then 'slower'
when difference_after_comparision=0 then 'equal'
when difference_after_comparision is null then 'unavailable'
end as flag
from store_benchmark_comparison
)
,
store_family_period_sales as (
select 
	t.store_nbr,
	t.family,
	sum(t.sales) filter (where t.date between cp.current_start_period and cp.current_end_peroid)as total_current_sales,
	sum(t.sales) filter (where t.date between cp.previous_start_period and cp.pervious_end_period)as total_previous_sales
from train as t
cross join comparison_periods as cp
group by t.family,t.store_nbr
having count(distinct date) filter (where t.date between cp.current_start_period and cp.current_end_peroid)=28 and
count(distinct date) filter (where t.date between cp.previous_start_period and cp.pervious_end_period)=28
)
,
store_family_growth as (
select 
	store_nbr,
	family,
	(total_current_sales-total_previous_sales)*100.0/nullif(total_previous_sales,0) as growth_percentage
from store_family_period_sales
)
,
store_family_growth_metrics as (
select 
	x.store_nbr,
	x.total_valid_count,
	x.total_positive_count,
	x.total_positive_count*100.0/nullif(x.total_valid_count,0) as positive_growth_percentage
from
(select 
	store_nbr,
	count(*) filter (where growth_percentage is not null) as total_valid_count,
	count(*) filter (where growth_percentage>0) as total_positive_count
from store_family_growth
group by store_nbr)x
)
,
store_growth_concentration_flag as (
select 
	store_nbr,
case
when positive_growth_percentage is null then 'unavailable'
when positive_growth_percentage<30 then 'yes'
else 'no'
end as flag_concentration
from store_family_growth_metrics	
)



















