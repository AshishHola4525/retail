/*Q7. Top Three Product Families per Store
Find the most important product families for every store.
•	Calculate total sales and sales contribution percentage by store and family.
•	Rank families within each store.
•	Return the top three families per store.
Technical constraint: Use DENSE_RANK() or ROW_NUMBER() according to your tie policy. 
Calculate contribution against the correct store-level total.*/


with store_family_sales as(select store_nbr, family, sum(sales) as total_sales
from train
group by store_nbr, family)
,
family_sales_contribution as (
select x.store_nbr,x.family,x.total_sales,
total_sales*100.0/nullif(store_total_sales,0) as percentage_contribution
from
(select store_nbr,family,total_sales,
sum(total_sales) over (partition by store_nbr) as store_total_sales
from store_family_sales)x
)
,
family_sales_ranking as (select store_nbr,family,total_sales,percentage_contribution,
row_number() over (partition by store_nbr order by total_sales desc) as ranking_order
from family_sales_contribution)

select store_nbr,family,total_sales,percentage_contribution,ranking_order
from family_sales_ranking
where ranking_order<=3;





















