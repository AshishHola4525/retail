/*Q9. Store Sales Percentile**
Benchmark every store against all other stores.
- Calculate lifetime sales and      average daily sales per store.
- Calculate each store's      percentile rank by lifetime sales.
- Segment stores into four      performance groups.
Technical constraint: Aggregate store metrics before applying PERCENT_RANK() or NTILE(4).
Explain how ties may affect percentile ranks and group sizes.*/


with store_daily_sales as (select store_nbr, sum(sales) as daily_sales from train group by store_nbr, date)
,
store_sales_metrics as (select store_nbr, sum(daily_sales) as total_lifetime_sales,
avg(daily_sales) as avg_daily_sales
from store_daily_sales
group by store_nbr)
,
store_sales_ranking as (select store_nbr,total_lifetime_sales,avg_daily_sales,
percent_rank() over (order by total_lifetime_sales desc) as percentile_rank,
ntile(4) over (order by total_lifetime_sales desc) as performance_group
from store_sales_metrics)

select store_nbr,total_lifetime_sales,avg_daily_sales,percentile_rank,
case 
when performance_group=1 then 'top performer'
when performance_group=2 then 'above avg performer'
when performance_group=3 then 'below avg performer'
when performance_group=4 then 'lowest performer'
end as performance_category
from store_sales_ranking;
















