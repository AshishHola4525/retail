/*Q24. Promotion Dependency Risk
Identify product families and stores that rely heavily on promotions.
•	Calculate each store-family combination's share of observations with positive promotions.
•	Compare average sales during promoted and non-promoted observations.
•	Identify combinations with high promotion exposure and weak non-promotion sales.
•	Create a risk category based on explicit thresholds.
Technical constraint: Use separate aggregates for promotion exposure and sales performance. 
Promotion presence is not proof that a sale was caused by a promotion.*/

with store_family_promotion_exposure as (
select 
	x.store_nbr,
	x.family,
	x.promoted_observations,
	y.total_observations,
	x.promoted_observations*1.0/y.total_observations as share_observations
from
(select 
	store_nbr,
	family,
	count(*) filter(where onpromotion>0) as promoted_observations
from train
group by store_nbr,family)x
join 
(
select 
	store_nbr,
	family,
	count(*) as total_observations 
from train
group by store_nbr,family)y
on x.store_nbr=y.store_nbr and x.family=y.family
)
,
store_family_promotion_performance as (
select 
	x.store_nbr,
	x.family,
	x.promotion_avg,
	x.no_promotion_avg,
	x.promotion_avg-x.no_promotion_avg as promotion_performance_comparision,
	x.share_observations
from
(select
	t.store_nbr,
	t.family,
	avg(t.sales) filter (where t.onpromotion=0) as no_promotion_avg,
	avg(t.sales) filter (where t.onpromotion>0) as promotion_avg,
	sf.share_observations
from train as t
join store_family_promotion_exposure as sf
on t.store_nbr=sf.store_nbr and t.family=sf.family
group by t.store_nbr,t.family,sf.share_observations)x
)
,
store_family_promotion_risk as(
select 
	x.store_nbr,
	x.family,
	x.no_promotion_avg,
	x.promotion_avg,
	x.share_observations,
case 
when x.non_promo_ratio is null then null
when x.non_promo_ratio=1 then 'similar'
when x.non_promo_ratio<1 then 'lower'
when x.non_promo_ratio>1 then 'higher'
end as non_promotion_average_sales
from
(select 
	store_nbr,
	family,
	no_promotion_avg,
	promotion_avg,
	share_observations,
	no_promotion_avg/nullif(promotion_avg,0) as non_promo_ratio
from store_family_promotion_performance)x
)


SELECT
    store_nbr,
    family,
CASE
WHEN share_observations >= 0.70 AND non_promotion_average_sales = 'lower'   THEN 'high-risk'
WHEN share_observations >= 0.70 AND non_promotion_average_sales = 'similar' THEN 'medium-risk'
WHEN share_observations >= 0.70 AND non_promotion_average_sales = 'higher'  THEN 'medium-risk'
WHEN share_observations <  0.70 AND non_promotion_average_sales = 'lower'   THEN 'medium-risk'
WHEN share_observations <  0.70 AND non_promotion_average_sales = 'similar' THEN 'low-risk'
WHEN share_observations <  0.70 AND non_promotion_average_sales = 'higher'  THEN 'low-risk'
ELSE 'unclassified'
END AS risk_category
FROM store_family_promotion_risk;












