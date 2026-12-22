create or replace view deliveries_vw as
select  *,
	date(truck_arrival) as truck_arrival_date,
    hour(truck_arrival) as truck_arrival_hour,
    timestampdiff(minute, truck_arrival, unload_start) as dock_waiting_time,
    timestampdiff(minute, unload_start, unload_end) as unloading_time,
    case
		when unload_end is null then 'incomplete'
		when timestampdiff(minute, unload_start, unload_end) < 30 then '<30m'
		when timestampdiff(minute, unload_start, unload_end) between 30 and 60 then '30-60m'
		else '60m+'
	end as unload_bucket
from df_deliveries_clean; 

create or replace view scans_vw as
select 
    s.*,
    hour(s.scan_timestamp) as scan_hour,
    case
        when s.zone in ('storage_a', 'storage_b') then 'storage'
        when s.zone = 'receiving' then 'receiving'
        else 'cross-dock' end as putaway_path,
    timestampdiff(minute, d.truck_arrival, s.scan_timestamp) as dock_to_stock_mins,
    case 
		when s.scan_timestamp is null then 1 else 0 end as missed_scan,
    case 
        when s.zone in ('storage_a', 'storage_b')
             and d.unload_status = 'complete'
             and timestampdiff(minute, d.truck_arrival, s.scan_timestamp) <= 240 then 1
        else 0 end as is_storage_sla_met
  	from df_scans_clean s
	inner join df_deliveries_clean d 
	on s.delivery_id = d.delivery_id;

create or replace view workers_vw as
select * from df_workers;