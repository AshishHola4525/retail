/*Q13. Day-of-Week Sales Analysis
Find recurring weekly patterns.
•	Calculate average sales by day of week, store, and product family.
•	Compare each weekday with the overall average for the same store and family.
•	Identify the strongest weekday for each store.
Technical constraint: Use EXTRACT(ISODOW FROM date) or another consistent weekday definition.
Avoid treating weekday numbers as ordered labels without defining the convention.*/

with weekday_sales as (select store_nbr,family, avg(sales) as avg_sales_week_day, extract(isodow from date)::int as week
from train
group by store_nbr,family,extract(isodow from date))
,
family_overall_avg as (select store_nbr,family,avg(sales) as avg_sales_sf
from train
group by store_nbr,family
)
,
weekday_comparison as (select ws.store_nbr,ws.family,ws.avg_sales_week_day,oa.avg_sales_sf,ws.week,
(ws.avg_sales_week_day-oa.avg_sales_sf)*100.0/nullif(oa.avg_sales_sf,0) as percentage_difference
from weekday_sales as ws
join family_overall_avg as oa
on ws.family=oa.family and ws.store_nbr=oa.store_nbr)
,
store_weekday_avg as (select store_nbr,week,sum(avg_sales_week_day) as store_weekday_avg_sales
from weekday_comparison
group by store_nbr,week)
,
strongest_weekday as (select row_number()over (partition by store_nbr order by store_weekday_avg_sales desc) as ranking,
store_nbr,week,store_weekday_avg_sales
from store_weekday_avg)

select ranking,
store_nbr,week,store_weekday_avg_sales
from strongest_weekday
where ranking=1;















