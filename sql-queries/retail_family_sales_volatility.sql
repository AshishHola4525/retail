/*Q10. Product Family Sales Volatility
Identify product families with unstable sales.
•	Calculate monthly sales per family.
•	Calculate average monthly sales, standard deviation, minimum, and maximum.
•	Calculate the coefficient of variation where mathematically valid.
•	Rank families from most to least volatile.
Technical constraint: Calculate volatility over monthly aggregates, not raw daily rows. 
Consider the effect of months with unusually high or low sales and include only comparable time periods.*/


with monthly_calendar as (
select generate_series(min_date,max_date,interval '1 month') as months
from
(select  date_trunc('month',max(date)) as max_date, date_trunc('month',min(date)) as min_date
from train
)x)
,
monthly_family_sales as (select family, date_trunc('month', date) as month, sum(sales) as total_monthly_sales
from train as t
group by family, date_trunc('month', date)
)
,
distinct_families as (select distinct family from train)
,
combined as (select df.family, mc.months,coalesce(mfs.total_monthly_sales,0) as total_monthly_sales
from distinct_families as df
cross join monthly_calendar as mc
left join monthly_family_sales as mfs
on mfs.family=df.family and mfs.month=mc.months)
,
family_volatility_metrics as (select family,
avg(total_monthly_sales) as average_sales,
stddev(total_monthly_sales) as standard_deviation,
max(total_monthly_sales) as max_sale,
min(total_monthly_sales) as min_sale
from combined
group by family
)
,
family_volatility_cv as (select family,average_sales,standard_deviation,max_sale,min_sale,
standard_deviation*100.0/nullif(average_sales,0) as cv
from family_volatility_metrics
)

select rank() over (order by cv desc nulls last) as ranking,
family,average_sales,standard_deviation,max_sale,min_sale,cv
from family_volatility_cv;















