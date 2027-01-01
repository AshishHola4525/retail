/*Q28. Sales Concentration & Pareto Analysis
Determine how concentrated sales are across stores and product families.
•	Rank stores by sales and calculate cumulative sales contribution.
•	Determine the smallest number of stores contributing to 80% of total sales.
•	Repeat for product families.
•	Compare concentration across store types.
Technical constraint: Use cumulative window sums after aggregation. Define how ties are handled around the 80% threshold.*/

with store_sales_metrics as (
select 
	t.store_nbr,
	s.type,
	sum(t.sales) as total_lifetime_sales
from train as t
join stores as s 
on t.store_nbr = s.store_nbr 
group by t.store_nbr, s.type
)
,
store_sales_concentration as (
select 
	x.sales_ranking,
	x.store_nbr,
	x.type,
	x.total_lifetime_sales,
	x.cumulative_sales,
	x.cumulative_sales * 100.0 / nullif(x.total_company_sales, 0) as percentage_of_total_comp_sales
from
(select 
	store_nbr,
	type,
	total_lifetime_sales,
	rank() over (order by total_lifetime_sales desc, store_nbr asc) as sales_ranking,
	sum(total_lifetime_sales) over (order by total_lifetime_sales desc, store_nbr asc
	rows between unbounded preceding and current row) as cumulative_sales,
	sum(total_lifetime_sales) over () as total_company_sales
from store_sales_metrics) x
)
,
stores_for_80_percent as (
select
	x.required_store + 1 as final_required_store
from (
select
	count(*) as required_store
from store_sales_concentration
where percentage_of_total_comp_sales < 80
) x
)
,
family_sales_metrics as (
select 
	t.family,
	sum(t.sales) as total_lifetime_sales
from train as t
join stores as s 
on t.store_nbr = s.store_nbr 
group by t.family
)
,
family_sales_concentration as (
select 
	x.sales_ranking,
	x.family,
	x.total_lifetime_sales,
	x.cumulative_sales,
	x.cumulative_sales * 100.0 / nullif(x.total_company_sales, 0) as percentage_of_total_comp_sales
from
(select 
	family,
	total_lifetime_sales,
	rank() over (order by total_lifetime_sales desc, family asc) as sales_ranking,
	sum(total_lifetime_sales) over (order by total_lifetime_sales desc, family asc
	rows between unbounded preceding and current row) as cumulative_sales,
	sum(total_lifetime_sales) over () as total_company_sales
from family_sales_metrics) x
)
,
families_for_80_percent as (
select
	x.required_family + 1 as final_required_family
from (
select
	count(*) as required_family
from family_sales_concentration
where percentage_of_total_comp_sales < 80
) x
)
,
store_type_concentration as (
select 
	store_nbr,
	type,
	total_lifetime_sales,
	total_lifetime_sales*100.0/nullif(store_type_total_sales,0) as percentage_contribution
from
(select 
	store_nbr,
	type,
	total_lifetime_sales,
	sum(total_lifetime_sales) over (partition by type) as store_type_total_sales
from store_sales_metrics)x
)
,
store_type_cumulative_concentration as (
select 
	rank() over (partition by type order by total_lifetime_sales desc, store_nbr asc) as ranking,
	sum(percentage_contribution) over (partition by type order by total_lifetime_sales desc, store_nbr asc) as cumulative_concentration,
	store_nbr,
	type,
	total_lifetime_sales,
	percentage_contribution
from store_type_concentration
)
,
store_type_80_percent as (
select 
	x.type,
	x.ranking,
	x.cumulative_concentration,
	x.rn
from
(select 
	type,
	ranking,
	cumulative_concentration,
	row_number() over (partition by type order by ranking asc) as rn
from store_type_cumulative_concentration
where cumulative_concentration>=80)x
where x.rn=1
)




















