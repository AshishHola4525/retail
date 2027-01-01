/*Q5. Store Type and Cluster Benchmark
Compare store performance by store type and cluster.
•	Total sales, average sales per store, and average daily sales.
•	Percentage contribution of each store type to company sales.
•	Rank clusters within each store type by average store sales.
Technical constraint: Aggregate at the correct store and date grain before calculating group benchmarks. 
Don't let the number of rows per store distort the comparison.*/

with store_daily_sales as (select store_nbr, date, sum(sales) as daily_sales
from train
group by store_nbr, date
),
store_sales_metrics as (select store_nbr, sum(daily_sales) as total_sales, avg(daily_sales) as avg_daily_sales
from store_daily_sales
group by store_nbr
),
store_benchmark as (select ssm.store_nbr, ssm.total_sales, ssm.avg_daily_sales, s.type, s.cluster
from store_sales_metrics as ssm
join stores as s
on ssm.store_nbr = s.store_nbr
),
type_cluster_metrics as (select type, cluster, sum(total_sales) as total_sales,
avg(total_sales) as avg_sales_per_store, avg(avg_daily_sales) as avg_daily_sales
from store_benchmark
group by type, cluster
),
type_sales_contribution as (select type, total_sales_per_type * 100.0 / nullif(company_total_sales, 0) as percentage_contribution
from (select sum(sales) as company_total_sales from train) as company_totals
cross join (select type, sum(total_sales) as total_sales_per_type from type_cluster_metrics group by type) as type_totals
),
cluster_ranking as (select type, cluster,
rank() over (partition by type order by avg_sales_per_store desc) as cluster_rank
from type_cluster_metrics
)

select tcm.type,tcm.cluster,tcm.total_sales,tcm.avg_sales_per_store,tcm.avg_daily_sales,tsc.percentage_contribution,cr.cluster_rank
from type_cluster_metrics as tcm
join type_sales_contribution as tsc
on tcm.type = tsc.type
join cluster_ranking as cr
on tcm.type = cr.type and tcm.cluster = cr.cluster
order by tcm.type,cr.cluster_rank,tcm.cluster;



















