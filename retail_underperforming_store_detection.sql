/*Q17. Underperforming Store Detection
Identify stores that consistently underperform their peer group.
•	Calculate each store's monthly sales.
•	Compare each store with the monthly average for its store type.
•	Count the months in which the store falls at least 15% below its peer benchmark.
•	Return stores that underperform in at least three distinct months.
Technical constraint: Calculate the benchmark at the store-type-month grain before joining it to store-month results.
Do not compare a partial month against a full month without accounting for coverage.*/


with store_monthly_sales as (select date_trunc('month',t.date) as month,t.store_nbr, s.type, sum(t.sales) as total_monthly_sales
from train as t
join stores as s
on t.store_nbr=s.store_nbr
group by t.store_nbr,s.type,date_trunc('month',t.date))
,
monthly_coverage as (select date_trunc('month',date) as month, count(distinct date) as date_count
from train
group by date_trunc('month',date))
,
complete_months as (select extract(day from(month + interval '1 month' - interval '1 day')) as days, month,date_count
from monthly_coverage
where extract(day from(month + interval '1 month' - interval '1 day'))=date_count
)
,
complete_store_monthly_sales as (select cm.days,cm.month,sms.store_nbr,sms.type,sms.total_monthly_sales
from store_monthly_sales as sms
join complete_months as cm
on sms.month=cm.month
)
,
store_type_monthly_benchmark as (select month,type,avg(total_monthly_sales) as benchmark_sales
from complete_store_monthly_sales
group by month,type)
,
store_monthly_comparison as (select csms.days,csms.month,csms.store_nbr,csms.type,csms.total_monthly_sales,stmb.benchmark_sales,
(csms.total_monthly_sales-stmb.benchmark_sales)*100.0/nullif(stmb.benchmark_sales,0) as benchmark_percentage
from complete_store_monthly_sales as csms
join store_type_monthly_benchmark as stmb
on csms.month=stmb.month and csms.type=stmb.type
)
,
store_underperformance as (select  store_nbr,
count(distinct month) filter (where benchmark_percentage<=-15) as total_underperformance
from store_monthly_comparison
group by store_nbr)

select store_nbr,total_underperformance
from store_underperformance
where total_underperformance>=3;











