/*Q21. Store Performance Composite Score
Build a composite score for stores using:
•	40% normalized sales performance.
•	25% normalized transaction volume.
•	20% sales growth.
•	15% promotion efficiency.
Display each component, final score, and overall store rank.
Technical constraint: Define normalization and promotion efficiency precisely. 
Handle zero denominators and avoid treating missing values as poor performance automatically.*/

with store_sales_metrics as (
select store_nbr, sum(sales) as total_sales
from train
group by store_nbr
)
,
store_transaction_metrics as (
select store_nbr, sum(transactions) as total_transactions
from transactions
group by store_nbr
)
,
store_monthly_sales as (
select store_nbr, date_trunc('month', date) as month, sum(sales) as monthly_sales
from train
group by store_nbr, date_trunc('month', date)
)
,
store_sales_growth as (
select
    store_nbr,
    month,
    (monthly_sales - lag(monthly_sales) over (partition by store_nbr order by month))
    * 100.0 /
    nullif(lag(monthly_sales) over (partition by store_nbr order by month), 0) as monthly_growth
from store_monthly_sales
)
,
store_sales_growth_1_row as (
select store_nbr, avg(monthly_growth) as avg_monthly_growth
from store_sales_growth
group by store_nbr
)
,
store_promotion_metrics as (
select
    store_nbr,
    avg(sales) filter (where onpromotion = 0) as avg_no_promotion_sales,
    avg(sales) filter (where onpromotion > 0) as avg_promoted_sales
from train
group by store_nbr
)
,
store_promotion_efficiency as (
select
    store_nbr,
    (avg_promoted_sales - avg_no_promotion_sales) * 100.0 /
    nullif(avg_no_promotion_sales, 0) as promotion_efficiency
from store_promotion_metrics
)
,
normalized_store_metrics as (
select
    ssm.store_nbr,
    (ssm.total_sales - min(ssm.total_sales) over())::numeric /
        nullif(max(ssm.total_sales) over() - min(ssm.total_sales) over(), 0) as sales_normalized,
    (stm.total_transactions - min(stm.total_transactions) over())::numeric /
        nullif(max(stm.total_transactions) over() - min(stm.total_transactions) over(), 0) as transactions_normalized,
    (ssg.avg_monthly_growth - min(ssg.avg_monthly_growth) over())::numeric /
        nullif(max(ssg.avg_monthly_growth) over() - min(ssg.avg_monthly_growth) over(), 0) as sales_growth_normalized,
    (spe.promotion_efficiency - min(spe.promotion_efficiency) over())::numeric /
        nullif(max(spe.promotion_efficiency) over() - min(spe.promotion_efficiency) over(), 0) as efficiency_normalized
from store_sales_metrics as ssm
join store_transaction_metrics as stm on ssm.store_nbr = stm.store_nbr
join store_sales_growth_1_row as ssg on ssm.store_nbr = ssg.store_nbr
join store_promotion_efficiency as spe on ssm.store_nbr = spe.store_nbr
)
,
store_composite_scores as (
select
    store_nbr,
    (
        coalesce(sales_normalized * 0.4, 0) +
        coalesce(transactions_normalized * 0.25, 0) +
        coalesce(sales_growth_normalized * 0.2, 0) +
        coalesce(efficiency_normalized * 0.15, 0)
    ) /
    nullif(
        case when sales_normalized is not null then 0.4 else 0 end +
        case when transactions_normalized is not null then 0.25 else 0 end +
        case when sales_growth_normalized is not null then 0.2 else 0 end +
        case when efficiency_normalized is not null then 0.15 else 0 end,
        0
    ) as adjusted_score
from normalized_store_metrics
)

select
    rank() over (order by s2.adjusted_score desc) as ranking,
    s1.store_nbr,
    s2.adjusted_score,
    s1.sales_normalized,
    s1.transactions_normalized,
    s1.sales_growth_normalized,
    s1.efficiency_normalized
from normalized_store_metrics as s1
join store_composite_scores as s2
    on s1.store_nbr = s2.store_nbr;

