/*Q2. Product Family Performance
Identify the strongest and weakest product families.
•	Total sales, average daily sales, number of stores selling the family, and number of dates with sales.
•	Percentage contribution to total company sales.
•	Rank product families by total sales.
Technical constraint: Use the correct sales grain and avoid counting repeated store-family-date rows as distinct product families.*/


with daily_family_sales as(select family,date,sum(sales) as daily_sales
from train
group by family,date)
,
family_sales_metrics as (select family, sum(daily_sales) as total_sales,
avg(daily_sales) as avg_daily_sales,
count(distinct date) as dates_with_sales
from daily_family_sales
group by family)
,
family_store_metrics as (select family, count(distinct store_nbr) as stores_selling
from train
group by family)
,
company_sales as (select sum(sales) as company_total_sales from train)
,
sales_contribution_pct as (select fsm1.family,fsm1.total_sales,fsm1.avg_daily_sales,fsm1.dates_with_sales,
fsm2.stores_selling,
cs.company_total_sales,
fsm1.total_sales*100.0/cs.company_total_sales as contribution_percent
from family_sales_metrics as fsm1
join family_store_metrics as fsm2
on fsm1.family=fsm2.family
cross join company_sales as cs
)

select family,total_sales,avg_daily_sales,dates_with_sales,stores_selling,company_total_sales,contribution_percent,
rank() over (order by total_sales desc) as sales_rank
from sales_contribution_pct;



















