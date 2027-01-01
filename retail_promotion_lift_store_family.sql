/*Q16. Promotion Lift by Store and Family
Identify store-family combinations that appear to benefit most from promotions.
•	Calculate average sales with and without promotions.
•	Calculate absolute and percentage sales lift.
•	Require a minimum number of observations in both groups.
•	Rank store-family combinations by promotion lift.
Technical constraint: Aggregate at the store-family-promotion-group grain.
Account for differences in baseline sales and avoid ranking combinations based on only one or two observations.*/

with store_family_promotion as (select family,store_nbr,count(*) as total_count, avg(sales) as avg_sales, sum(sales) as total_sales,
case
when onpromotion=0 then 'no-promotion'
when onpromotion>0 then 'promoted'
end as status
from train
group by family,store_nbr,
case
when onpromotion=0 then 'no-promotion'
when onpromotion>0 then 'promoted' end)
,
store_family_promotion_comparison as (select family,store_nbr,
avg(avg_sales) filter(where status='no-promotion') as avg_no_promotion,
avg(avg_sales) filter(where status='promoted') as avg_promoted,
sum(total_count) filter(where status='promoted') as count_promoted
from store_family_promotion
group by family,store_nbr
)
,
store_family_promotion_lift as (select family,store_nbr,avg_no_promotion,avg_promoted,count_no_promotion,count_promoted,
avg_promoted-avg_no_promotion as absolute_sales_lift,
(avg_promoted-avg_no_promotion)*100.0/nullif(avg_no_promotion,0) as percentage_sales_lift
from store_family_promotion_comparison)
,
qualified_store_family_lift as (select  family,store_nbr,avg_no_promotion,avg_promoted,count_no_promotion,count_promoted,absolute_sales_lift,
percentage_sales_lift
from store_family_promotion_lift
where count_no_promotion>=30 and count_promoted>=30
)
,
promotion_lift_ranking as (
select  rank() over (order by absolute_sales_lift desc) as absolute_ranking,
rank() over (order by percentage_sales_lift desc) as percentage_rank,
family,store_nbr,avg_no_promotion,avg_promoted,count_no_promotion,count_promoted,absolute_sales_lift,percentage_sales_lift
from qualified_store_family_lift)

select absolute_ranking,percentage_rank,
family,store_nbr,avg_no_promotion,avg_promoted,count_no_promotion,count_promoted,absolute_sales_lift,percentage_sales_lift
from promotion_lift_ranking;










