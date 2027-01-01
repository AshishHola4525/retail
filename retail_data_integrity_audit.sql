/*Q26. Retail Data Integrity Audit
Create a diagnostic report that checks:
•	Duplicate IDs in train and test.
•	Duplicate store-date records in transactions.
•	Sales rows with unmatched store numbers.
•	Missing oil prices and gaps in oil-price dates.
•	Unexpected negative sales or promotion counts.
•	Duplicate holiday/event records and conflicting event information.
Display issue type, affected row count, and example identifiers.
Technical constraint: This is a read-only diagnostic report. Don't delete or modify records.
Distinguish legitimate multiple events on one date from true duplicates.*/

with train_duplicate_ids as (
select
	x.id,
	x.id_total_count
from
(select 
	id,
	count(*) as id_total_count
from train
group by id)x
where x.id_total_count>1
)
,
test_duplicate_ids as (
select
	x.id,
	x.id_total_count
from
(select 
	id,
	count(*) as id_total_count
from test
group by id)x
where x.id_total_count>1
)
,
duplicate_transaction_records as (
select 
	x.date,
	x.store_nbr,
	x.tran_total_count
from
(select 
	date,
	store_nbr,
	count(*) as tran_total_count
from transactions
group by date,store_nbr)x
where tran_total_count>1
)
,
unmatched_store_numbers as (
select 
	t.id,
	t.store_nbr
from train as t
left join stores as s
on t.store_nbr=s.store_nbr 
where s.store_nbr is null
)
,
missing_oil_prices as(
select 
	date
from oil
where dcoilwtico is null
)
,
expected_oil_calendar as(
select 
	generate_series(min(date),max(date), interval '1 day')::date as date
from oil
)
,
oil_date_gaps as (
select 
	eoc.date
from expected_oil_calendar as eoc
left join oil as o
on eoc.date=o.date
where o.date is null
)
,
negative_sales as (
select 
	id,
	sales
from train
where sales<0
)
,
negative_promotions as (
select 
	id,
	onpromotion
from train
where onpromotion<0
)
,
duplicate_holiday_records as (
select 
	x.date,
	x.type,
	x.locale,
	x.locale_name,
	x.description,
	x.transferred,
	x.total_duplicate_holiday_record
from
(select 
	 date,
	 type,
	 locale,
	 locale_name,
	 description,
	 transferred,
	 count(*) as total_duplicate_holiday_record
from holidays_events
group by date,type,locale,locale_name,description,transferred)x
where x.total_duplicate_holiday_record>1
)
,
conflicting_holiday_information as (
select 
	x.date,
	x.locale,
	x.locale_name,
	x.conflicting_info_type,
	x.conflicting_info_description
from
(select 
	date,
	locale,
	locale_name,
	count(distinct type) as conflicting_info_type,
	count(distinct description) as conflicting_info_description
from holidays_events
group by date,locale,locale_name)x
where x.conflicting_info_type>1 or x.conflicting_info_description>1
)










































