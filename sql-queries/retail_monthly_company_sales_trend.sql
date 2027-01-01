/*Q11. Monthly Company Sales Trend
Build a monthly sales report for the whole business.
•	Total sales and month-over-month growth.
•	Previous month's sales and absolute change.
•	Year-over-year change for comparable months.
•	Best and worst sales months.
Technical constraint: Generate a complete monthly calendar before calculating month-to-month and year-to-year comparisons. 
Missing months must be represented consistently*/

with monthly_calendar as (select  generate_series(
date_trunc('month', min(date)),
date_trunc('month', max(date)), interval '1 month') as months
from train
)
,
monthly_company_sales as (select date_trunc('month', date) as month, sum(t.sales) as total_sales_per_month
from train as t
group by date_trunc('month', date)
)
,
complete_monthly_sales as (select months,coalesce(total_sales_per_month,0) as total_sales_per_month
from monthly_calendar as mc
left join monthly_company_sales as mcs
on mc.months=mcs.month)
,
monthly_sales_changes as (
select x.months,x.total_sales_per_month,x.previous_sales_per_month,
x.total_sales_per_month-x.previous_sales_per_month as absolute_change
from
(select months,total_sales_per_month,
lag(total_sales_per_month) over (order by months) as previous_sales_per_month
from complete_monthly_sales)x
)
,
monthly_growth_metrics as (select months,total_sales_per_month,previous_sales_per_month,absolute_change,
absolute_change*100.0/nullif(previous_sales_per_month,0) as mom_growth
from monthly_sales_changes
)
,
yearly_sales_changes as (select months,total_sales_per_month,previous_sales_per_month,absolute_change,mom_growth,
total_sales_per_month-lag(total_sales_per_month,12) over (order by months) as yoy_change
from monthly_growth_metrics
)
,
yearly_growth_metrics as (select months,total_sales_per_month,previous_sales_per_month,absolute_change,mom_growth,yoy_change,
yoy_change*100.0/nullif(lag(total_sales_per_month,12) over (order by months),0) as yoy_percentage_change
from yearly_sales_changes
)
,
monthly_sales_ranking as (select months,total_sales_per_month,previous_sales_per_month,absolute_change,mom_growth,yoy_change,yoy_percentage_change,
rank() over (order by total_sales_per_month asc) as worst_month,
rank() over (order by total_sales_per_month desc) as best_month
from yearly_growth_metrics
)


select worst_month,best_month,months,total_sales_per_month,previous_sales_per_month,absolute_change,mom_growth,yoy_change,yoy_percentage_change
from monthly_sales_ranking;
















