# Overall Dock-to-Stock SLA Compliance Rate (%)

# What percentage of inbound items are put away into storage within the target 4-hour SLA window?
with cte as (
	select 
		c.Delivery_ID,
		c.truck_arrival,
		s.scan_id,
		zone,
		scan_timestamp, timestampdiff(minute, truck_arrival, scan_timestamp) as putaway_time
	from df_deliveries_clean c
	inner join df_scans_clean s on c.delivery_id = s.delivery_id
	where c.Unload_status = 'complete' and (zone  = 'Storage_A' or zone = 'Storage_B')
     
	)
, cte2 as (
select delivery_id, scan_id, zone, putaway_time,
	case 
		when putaway_time <= 240 then 'Yes'
        else 'No' end as On_time_storage_putaway
from cte
)

select 
	round((count(case when zone = 'Storage_A'and On_time_storage_putaway = 'Yes' then 1 end)*100/count(case when zone = 'Storage_A' then 1 end)),2) as As_per_SLA_A,
    round((count(case when zone = 'Storage_B'and On_time_storage_putaway = 'Yes' then 1 end)*100/count(case when zone = 'Storage_B' then 1 end)),2) as As_per_SLA_B
from cte2;

# Average Unload Duration & Peak Dock Congestion
# What is the average unloading time per truck, and which arrival hours experience dock door bottlenecks?

select unload_status,
	max(timestampdiff(minute, unload_start, unload_end)) as maximum_unloading_time,
    min(timestampdiff(minute, unload_start, unload_end)) as minimum_unloading_time,
	round(avg(timestampdiff(minute, unload_start, unload_end))) as avg_unloading_time
from df_deliveries_clean
where unload_status = 'complete'
group by unload_status;

select time_format(truck_arrival, '%H:%i:%s') as time_slot , count(delivery_id) as delivery_count
from df_deliveries_clean
group by time_format(truck_arrival, '%H:%i:%s')
order by delivery_count desc;

# Incomplete Unload Exception Rate
#Question: What proportion of total truck deliveries remain in an 'Incomplete' unload status?
select 
 count(case when Unload_status = 'Complete' then 1 end) as complete,
 count(case when Unload_status = 'Incomplete' then 1 end) as incomplete,
 round((count(case when Unload_status = 'Incomplete' then 1 end)*100/count(delivery_id)),2) as incomplete_delivery
from df_deliveries_clean;

# Cross-Dock Velocity vs. Standard Putaway
#Question: How much faster is cross-dock processing compared to standard rack storage putaway?


WITH Path_Speed AS (
    SELECT 
        CASE 
            WHEN s.zone = 'Cross-Dock' THEN 'Cross-Dock'
            ELSE 'Standard Rack Storage'
        END AS putaway_path,
        AVG(TIMESTAMPDIFF(MINUTE, d.truck_arrival, s.scan_timestamp)) AS avg_mins
    FROM df_deliveries_clean d
    INNER JOIN df_scans_clean s 
        ON d.Delivery_ID = s.Delivery_ID
    WHERE d.Unload_Status = 'Complete' 
      AND s.zone != 'Receiving'
    GROUP BY putaway_path
)
SELECT 
    ROUND(MAX(CASE WHEN putaway_path = 'Cross-Dock' THEN avg_mins END), 2) AS cross_dock_mins,
    ROUND(MAX(CASE WHEN putaway_path = 'Standard Rack Storage' THEN avg_mins END), 2) AS standard_storage_mins,
    ROUND(
        MAX(CASE WHEN putaway_path = 'Standard Rack Storage' THEN avg_mins END) - 
        MAX(CASE WHEN putaway_path = 'Cross-Dock' THEN avg_mins END), 
    2) AS minutes_saved,
    ROUND(
        (MAX(CASE WHEN putaway_path = 'Standard Rack Storage' THEN avg_mins END) - 
         MAX(CASE WHEN putaway_path = 'Cross-Dock' THEN avg_mins END)) * 100.0 / 
        MAX(CASE WHEN putaway_path = 'Standard Rack Storage' THEN avg_mins END), 
    2) AS pct_faster
FROM Path_Speed;

# Total Delivery Processing Window (First vs. Last Scan Delta)
# Q: How many hours does it take from offloading the first pallet of a Delivery_ID to putaway of the final pallet?

select d.delivery_id, count(scan_id) as item_count, 
	d.unload_start, max(scan_timestamp) as last_putaway_time,
    round((timestampdiff(minute, unload_start, max(scan_timestamp)))/60,2) as final_put_awaytime
from df_scans_clean s 
join df_deliveries_clean d on s.Delivery_ID = d.delivery_id
where d.unload_status <> 'Incomplete' and s.zone <> 'Receiving'
group by d.delivery_id, d.unload_start
order by final_put_awaytime desc, item_count desc;

# Shift-Wise Scan Velocity (Items / Worker)
# Q: How does total scan output and average scans per worker compare across Morning, Evening, and Night shifts?

select shift, count(scan_id) scan_count, count(distinct s.worker_id) as worker_count,
	round((count(scan_id)/count( distinct s.worker_id)),2) as avg_scans
from df_scans_clean s 
join df_workers w on s.Worker_ID = w.worker_id
group by shift
order by avg_scans desc;

# Within-Shift Worker Productivity Ranking

with cte as (	
	select shift, s.worker_id, count(scan_id) as scan_count,
		dense_rank() over(partition by shift order by count(scan_id) desc) as rnk
	from df_scans_clean s 
	join df_workers w on s.Worker_ID = w.worker_id
	group by shift, s.worker_id
)
select * from cte
where rnk < 4;

# Peak Hourly Floor Scan Velocity
# Question: What are the peak operating hours for barcode scans across 24 hours?

select hour(scan_timestamp) as hour_mark, count(scan_id) as scan_count
from df_scans_clean
where Scan_Timestamp is not null 
group by hour(scan_timestamp)
order by scan_count desc;

# Hardware & Compliance Failure Audit Rate
# Question: What percentage of total expected scans ended up as uncaptured/missed scans across zones?

select zone, count(*) as missed_scans,
	sum(case when scan_timestamp is null then 1 end) as missed_scans,
    round((sum(case when scan_timestamp is null then 1 end)*100/count(*)),2) as pct_missed
from df_scans_clean
group by zone;


# Pre-Unload Dock Wait Time (Yard-to-Dock Delay)
# Question: How long do trucks wait after arriving (truck_arrival) before unloading actually begins (unload_start)?
Select 
    hour(truck_arrival) as arrival_hour,
    count(delivery_id) as truck_count,
    round(avg(timestampdiff(minute, truck_arrival, unload_start)), 2) as avg_dock_wait_mins
FROM df_deliveries_clean
WHERE unload_start IS NOT NULL
GROUP BY HOUR(truck_arrival)
ORDER BY avg_dock_wait_mins DESC;


# Shift-Wise Dock-to-Stock SLA Compliance (3-Table Join)
# Question: Which shift (Morning, Evening, or Night) has the lowest 4-hour Dock-to-Stock SLA compliance rate?

SELECT 
    w.shift,
    COUNT(s.scan_id) AS total_storage_items,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, d.truck_arrival, s.scan_timestamp)), 2) AS avg_putaway_mins,
    ROUND(
        SUM(CASE WHEN TIMESTAMPDIFF(MINUTE, d.truck_arrival, s.scan_timestamp) <= 240 THEN 1 ELSE 0 END) * 100.0 / COUNT(s.scan_id), 
        2
    ) AS sla_compliance_pct
FROM df_scans_clean s
INNER JOIN df_deliveries_clean d 
    ON s.Delivery_ID = d.Delivery_ID
INNER JOIN df_workers w 
    ON s.Worker_ID = w.Worker_ID
WHERE d.Unload_Status = 'Complete'
  AND s.zone IN ('Storage_A', 'Storage_B')
GROUP BY w.shift
ORDER BY sla_compliance_pct ASC;