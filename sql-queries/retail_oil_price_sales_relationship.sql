/*Q15. Oil Price and Sales Relationship
Explore whether oil-price changes coincide with sales changes.
•	Calculate daily company sales.
•	Join daily oil prices to sales dates.
•	Calculate monthly average oil prices and monthly sales.
•	Compare month-over-month percentage changes in oil prices and sales.
Technical constraint: The oil dataset contains missing values. 
Decide how to handle them explicitly; don't silently treat missing prices as zero. 
Describe the result as an association, not proof of causation*/

with daily_company_sales as (select date, sum(sales) as daily_company_sales
from train
group by date)
,
daily_sales_oil as (select dcs.date,dcs.daily_company_sales,o.dcoilwtico
from daily_company_sales as dcs
left join oil as o
on dcs.date=o.date)
,
monthly_sales_oil as (select date_trunc('month', date) as month,avg(dcoilwtico) as monthly_avg_oil_price,
sum(daily_company_sales) as monthly_sales 
from daily_sales_oil
group by  date_trunc('month', date)
)
,
monthly_changes as (select month,
monthly_avg_oil_price, lag(monthly_avg_oil_price) over (order by month) as previous_monthly_avg_oil_price,
monthly_sales, lag(monthly_sales) over (order by month) as previous_monthly_sales
from monthly_sales_oil
)
,
monthly_percentage_changes as (select month, 
monthly_avg_oil_price,previous_monthly_avg_oil_price, 
(monthly_avg_oil_price-previous_monthly_avg_oil_price)*100.0/nullif(previous_monthly_avg_oil_price,0) as avg_percentage_change,
monthly_sales,previous_monthly_sales,
(monthly_sales-previous_monthly_sales)*100.0/nullif(previous_monthly_sales,0) as sales_percentage_change
from monthly_changes
)


select month,round(monthly_avg_oil_price,2) as monthly_avg_oil_price,round(previous_monthly_avg_oil_price,2) as previous_monthly_avg_oil_price, 
round(avg_percentage_change,2) as avg_percentage_change,
round(monthly_sales,2) as monthly_sales,round(previous_monthly_sales,2)as previous_monthly_sales,
round(sales_percentage_change,2) as sales_percentage_change
from monthly_percentage_changes
order by month;
































