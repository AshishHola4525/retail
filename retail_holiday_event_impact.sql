/*Q14. Holiday and Event Impact
Evaluate how sales differ around holidays and events.
•	Calculate sales on holiday/event dates and ordinary dates.
•	Compare sales by event type and locale.
•	Measure sales changes in a defined window before and after each event.
•	Identify events associated with the largest sales increases and decreases.
Technical constraint: holidays_events can contain multiple records for one date.
Deduplicate or aggregate the calendar to the intended date-level grain before joining to sales, or sales may be multiplied.*/


with event_calendar as (select  date, 
jsonb_agg(distinct type) as type,jsonb_agg(distinct locale) as locale,jsonb_agg(distinct locale_name) as locale_name
,jsonb_agg(distinct description) as description
from holidays_events
group by date)
,
daily_sales as (select date,sum(sales) as daily_sales
from train
group by date
)
,
event_daily_sales as (select ec.date,ec.type,ec.locale,ec.locale_name,ec.description,ds.daily_sales
from event_calendar as ec
join daily_sales as ds
on ec.date=ds.date)
,
ordinary_daily_sales as (select ds.date, ds.daily_sales
from daily_sales as ds
left join event_calendar as ec
on ds.date=ec.date
where ec.date is null
)
,
sales_comparison as (select event_avg_sales,ordinary_avg_sales
from
(select avg(daily_sales) as event_avg_sales from event_daily_sales)x
cross join
(select avg(daily_sales) as ordinary_avg_sales from ordinary_daily_sales)y
)
,
event_sales_impact as(select event_avg_sales,ordinary_avg_sales,
(event_avg_sales-ordinary_avg_sales)*100.0/nullif(ordinary_avg_sales,0) as percentage_difference
from sales_comparison
)
,
expanded_event_types as (select eds.date,eds.daily_sales,t.type
from event_daily_sales as eds
cross join lateral jsonb_array_elements_text(eds.type) as t(type)
)
,
expanded_event_locales as (select eds.date,eds.daily_sales,l.locale
from event_daily_sales as eds
cross join lateral jsonb_array_elements_text(eds.locale) as l(locale))
,
expanded_event_details as (select eet.date,eet.type,eel.locale,eet.daily_sales
from expanded_event_types as eet
join expanded_event_locales as eel
on eet.date=eel.date
)
,
event_type_locale_salesa as (select type,locale,sum(daily_sales) as total_sales_tl, avg(daily_sales) as avg_sales_tl,count(*) as event_date_count
from expanded_event_details
group by type,locale
)
,
event_window_sales as (select eds.date,
eds.daily_sales as event_day_sales,
avg(before_sales.daily_sales) as avg_sales_before,
avg(after_sales.daily_sales) as avg_sales_after
from event_daily_sales as eds
left join daily_sales as before_sales
on before_sales.date between eds.date - interval '7 days'
and eds.date - interval '1 day'
left join daily_sales as after_sales
on after_sales.date between eds.date + interval '1 day'
and eds.date + interval '7 days'
group by eds.date, eds.daily_sales
)
,
event_sales_changes as (select date,event_day_sales,avg_sales_before,avg_sales_after,
(avg_sales_after-avg_sales_before)*100.0/nullif(avg_sales_before,0) as percentage_change
from event_window_sales
)
,
event_impact_ranking as (select *,
rank() over(order by percentage_change desc nulls last) as highest_increase,
rank() over(order by percentage_change asc nulls last) as highest_decrease
from event_sales_changes
)
select *
from event_impact_ranking
order by date;
































