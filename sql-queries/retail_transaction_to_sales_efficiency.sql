/*Q18. Transaction-to-Sales Efficiency
Management wants to find stores where transaction volume and sales performance diverge.
•	Calculate monthly sales, transactions, and sales per transaction by store.
•	Calculate each store's share of company sales and share of company transactions.
•	Flag stores whose transaction share is substantially higher than their sales share.
Technical constraint: Aggregate sales and transactions separately at store-month grain. 
A high transaction share does not automatically mean poor performance; consider differences in average basket value.*/

with store_monthly_sales as (
select 
		store_nbr, 
		date_trunc('month',date) 	as month,
		sum(sales)					as monthly_sales
from train
group by store_nbr,date_trunc('month',date)
)
,
store_monthly_transactions as (
select 
	store_nbr,
	date_trunc('month', date) 	as month,
	sum(transactions) 			as monthly_transactions
from transactions
group by store_nbr,
		 date_trunc('month', date)
)
,
store_monthly_metrics as (
select 
	sms.store_nbr,
	sms.month,
	sms.monthly_sales,
	smt.monthly_transactions,
	sms.monthly_sales/nullif(smt.monthly_transactions,0) as sales_per_transaction
from store_monthly_sales as sms
join store_monthly_transactions as smt
on sms.store_nbr=smt.store_nbr and sms.month=smt.month
)
,
company_monthly_totals as (
select 
	x.month,
	x.total_sales,
	y.total_transactions
from
(select 
	month,
	sum(monthly_sales)  as total_sales
from store_monthly_sales
group by month)x
join 
(select 
	month,
	sum(monthly_transactions)  as total_transactions
from store_monthly_transactions
group by month)y
on x.month=y.month
)
,
store_monthly_shares as (
select 
	smm.store_nbr,
	smm.month,
	smm.sales_per_transaction,
	smm.monthly_transactions,
	smm.monthly_sales*100.0/nullif(cmt.total_sales,0) as ms_share,
	smm.monthly_transactions*100.0/nullif(cmt.total_transactions,0) as mt_shares
from store_monthly_metrics as smm
join company_monthly_totals as cmt
on smm.month=cmt.month
)
,
store_efficiency_flags as (
select 
	store_nbr,
	month,
	sales_per_transaction,
	ms_share,
	mt_shares,
case 
when mt_shares-ms_share>5 then 'substantially higher'
when mt_shares-ms_share>0 and mt_shares-ms_share<=5 then 'slightly'
when mt_shares-ms_share<=0 then 'no higher'
end as transaction_share
from store_monthly_shares
)

select 
	store_nbr,
	month,
	sales_per_transaction,
	ms_share,
	mt_shares,
	transaction_share
from store_efficiency_flags
where transaction_share='substantially higher';











