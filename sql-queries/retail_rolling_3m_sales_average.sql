/*Q12. Rolling Three-Month Sales Average
Calculate monthly sales and the rolling three-month average.
•	Include the current month and the preceding two calendar months.
•	Calculate rolling average sales per store and for the whole company.
•	Identify months where actual sales fall at least 20% below the rolling average.
Technical constraint: Use a calendar-complete monthly series.
A rolling window over only months with observed sales can produce misleading results.*/


with monthly_calendar as (select generate_series(
date_trunc('month', min(date)),
date_trunc('month', max(date)),
interval '1 month'
) as months from train)
,
complete as (select distinct(t.store_nbr),mc.months
from train as t
cross join monthly_calendar as mc)
,
monthly_store_sales as (select store_nbr, date_trunc('month', date) as month, sum(sales) as total_sales
from train
group by store_nbr, date_trunc('month', date)
)
,
complete_monthly_store_sales as (select c.store_nbr,c.months,coalesce(mss.total_sales,0) as total_sales
from complete as c
left join monthly_store_sales as mss
on c.store_nbr=mss.store_nbr and c.months=mss.month)
,
rolling_avg as (select store_nbr,months,total_sales,
avg(total_sales) over (partition by store_nbr order by months rows between 2 preceding and current row) as three_month_avg
from complete_monthly_store_sales
)
,
store_sales_decline as (
select x.store_nbr,x.months,x.total_sales,x.three_month_avg,x.sales_percentage
from
(select store_nbr,months,total_sales,three_month_avg,
(three_month_avg-total_sales)*100.0/nullif(three_month_avg,0) as sales_percentage
from rolling_avg)x
where x.sales_percentage>=20
)

select  store_nbr,months,total_sales,three_month_avg,sales_percentage
from store_sales_decline;











