/*Q4. Promotion Performance by Product Family
Compare sales on promotion days against sales on non-promotion days.
•	Total sales, average sales per store-family-day, and number of observations for each promotion group.
•	Percentage difference between average sales for promoted and non-promoted observations.
•	Identify product families with the largest positive difference.
Technical constraint: onpromotion is a count of products on promotion, not a simple Boolean flag. 
Define the groups explicitly and distinguish zero promotions from positive promotion counts.*/


with promotion_groups as (select family,date,store_nbr,sales,
case when onpromotion=0 then 'no-promotion' else 'promoted'
end as promotion
from train
)
,
family_promotion_metrics as (select family,promotion, sum(sales) as total_sales, avg(sales) as avg_sales, count(*) as observations
from promotion_groups
group by family,promotion)
,
family_promotion_comparison as (select family,
avg(avg_sales) filter(where promotion='promoted')   as  promoted_avg_sales,
avg(avg_sales) filter(where promotion='no-promotion')   as  non_promoted_avg_sales,
sum(total_sales) filter(where promotion='promoted')   as  promoted_total_sales,
sum(total_sales) filter(where promotion='no-promotion')   as  non_promoted_total_sales,
sum(observations) filter(where promotion='promoted')   as  promoted_observations,
sum(observations) filter(where promotion='no-promotion')  as  non_promoted_observations
from family_promotion_metrics
group by family
),
family_promotion_difference as (select family, promoted_avg_sales,non_promoted_avg_sales,
promoted_total_sales,non_promoted_total_sales,promoted_observations,non_promoted_observations,
((promoted_avg_sales-non_promoted_avg_sales)*100.0)/nullif(non_promoted_avg_sales,0) as percentage_difference
from family_promotion_comparison
)

select family,promoted_avg_sales,non_promoted_avg_sales,percentage_difference,
promoted_total_sales,non_promoted_total_sales,promoted_observations,non_promoted_observations,
rank()over (order by percentage_difference desc) as promotion_lift_rank
from family_promotion_difference
where percentage_difference is not null;































