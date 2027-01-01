/*Q20. Product Family Mix Shift
Determine whether a store's sales mix is changing over time.
•	Calculate each family's percentage contribution to store sales by month.
•	Compare the current month's share with the previous month's share.
•	Identify families whose share increased by at least five percentage points.
•	Rank the largest changes per store.
Technical constraint: Compute monthly store totals and family totals separately at the correct grain. 
Compare percentage-point changes, not relative percentage changes, unless explicitly required.*/


with store_family_monthly_sales as (
select 
	store_nbr,
	family,
	date_trunc('month', date) as month,
	sum(sales) as total_monthly_sales
from train
group by store_nbr,family,date_trunc('month', date)
)
,
store_monthly_totals as (
select 
	store_nbr,
	month,
	sum(total_monthly_sales) as total_store_monthly_sales
from store_family_monthly_sales
group by store_nbr,month
)
,
store_family_monthly_share as (
select 
	sfms.store_nbr,
	sfms.family,
	sfms.month,
	sfms.total_monthly_sales*100.0/nullif(smt.total_store_monthly_sales,0) as family_percentage_contribution
from store_family_monthly_sales as sfms
join store_monthly_totals as smt
on sfms.store_nbr=smt.store_nbr and sfms.month=smt.month
)
,
store_family_share_changes as (
select 
	store_nbr,
	family,
	month,
	family_percentage_contribution,
	lag(family_percentage_contribution) over (partition by store_nbr,family order by month) as previous_family_percentage_contribution
from store_family_monthly_share
)
,
store_family_share_diff as(
select 
	store_nbr,
	family,
	month,
	family_percentage_contribution-previous_family_percentage_contribution as percentage_points
from store_family_share_changes
)
,
store_family_change_ranking as (
select 
	row_number() over (partition by store_nbr order by percentage_points desc) as ranking,
	store_nbr,
	family,
	month,
	percentage_points
from store_family_share_diff
)
,
condition_meet_req as (
select 
	ranking,
	store_nbr,
	family,
	month,
	percentage_points
from store_family_change_ranking
where percentage_points >=5 
)


select * from condition_meet_req order by store_nbr,ranking;











