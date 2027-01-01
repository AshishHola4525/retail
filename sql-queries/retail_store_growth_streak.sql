/*Q19. Store Growth Streak
Find stores whose monthly sales increase consistently.
•	Identify three consecutive calendar months where sales strictly increase.
•	Return store number, first month, last month, and sales for all three months.
•	Identify stores with multiple qualifying growth streaks.
Technical constraint: Use LAG() or a self-join over monthly aggregates. 
Ensure the months are consecutive calendar months, not merely consecutive rows with observations*/


with store_family_sales as (
select 
	store_nbr, 
	family, 
	sum(sales) as total_sf_sales
from train
group by store_nbr, family)
,
store_family_ranking as (
select 
	store_nbr,
	family,
	total_sf_sales,
	row_number() over (partition by store_nbr order by total_sf_sales desc) as ranking
from store_family_sales)
,
store_total_sales as (
select 
	store_nbr,
	sum(total_sf_sales) as total_store_sales
from store_family_ranking
group by store_nbr
)
,
store_family_contribution as (
select 
	sfr.ranking,
	sfr.store_nbr,
	sfr.family,
	sfr.total_sf_sales*100.0/nullif(sts.total_store_sales,0) as sales_contribution,
	sum(sfr.total_sf_sales*100.0/nullif(sts.total_store_sales,0)) over (partition by sfr.store_nbr order by sfr.ranking) as cumulative_sales_percentage
from store_family_ranking as sfr
join store_total_sales as sts
on sfr.store_nbr=sts.store_nbr
)
,
store_concentration as (
select 
	store_nbr,
	sum(sales_contribution) as total
from store_family_contribution
where ranking<=3
group by store_nbr)


select store_nbr,total 
from store_concentration
where total>60
order by total desc;















