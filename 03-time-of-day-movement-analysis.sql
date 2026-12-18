-- OBJECTIVE:
-- Analyse station-level bike movements during weekday
-- morning and evening commuter periods.

-- METHOD:
-- 1. Categorise journeys by departure and arrival time.
-- 2. Aggregate departures and arrivals by station.
-- 3. Join the aggregates using station IDs and time categories.
-- 4. Calculate net movements and rank stations.

-- BUSINESS PURPOSE:
-- Identify stations with recurring demand imbalances
-- and potential opportunities for bike redistribution.

--
-- split all departures into rush hour slots to track key activity time - mornings, evenings or other.
-- rush hour assumptions:
-- mornings cover monday to friday between 07:00 and 09:59.
-- evenings cover monday to friday between 16:00 and 18:59.
-- these assumptions may be refined to be more particular.
-- other covers every other period of time across the week.
with departure_counts as ( 
SELECT
  start_station_id,
  ANY_VALUE(start_station_name) AS departure_station,
    CASE 
  when EXTRACT(DAYOFWEEK FROM start_date) between 2 and 6 and EXTRACT(HOUR FROM start_date) between 7 and 9 then 'mornings'
  when EXTRACT(DAYOFWEEK FROM start_date) between 2 and 6 and EXTRACT(HOUR FROM start_date) between 16 and 18 then 'evenings'
  else 'other'
  end as time_of_day,
  count(*) as departures_per_time
FROM `bigquery-public-data.san_francisco_bikeshare.bikeshare_trips`
group by start_station_id, time_of_day
),
-- split all arrivals into rush hour slots to track key activity time - mornings, evenings or other.
arrival_counts as ( 
SELECT
  end_station_id,
  ANY_VALUE(end_station_name) AS arrival_station,
  CASE 
  when EXTRACT(DAYOFWEEK FROM end_date) between 2 and 6 and EXTRACT(HOUR FROM end_date) between 7 and 9 then 'mornings'
  when EXTRACT(DAYOFWEEK FROM end_date) between 2 and 6 and EXTRACT(HOUR FROM end_date) between 16 and 18 then 'evenings'
  else 'other'
  end as time_of_day,
  count(*) as arrivals_per_time
FROM `bigquery-public-data.san_francisco_bikeshare.bikeshare_trips`
group by end_station_id, time_of_day
)
-- bringing together all of the data split up earlier. Identifying highest net departure and net arrival stations. Use of full outer join to include stations with only departures or arrivals.
select 
COALESCE(d.departure_station, a.arrival_station) AS station,
COALESCE(d.time_of_day, a.time_of_day) AS time_of_day,
coalesce(d.departures_per_time,0) as departures_per_time,
coalesce(a.arrivals_per_time,0) as arrivals_per_time,
coalesce(d.departures_per_time,0) - coalesce(a.arrivals_per_time,0) as net_departures,
dense_rank () OVER(PARTITION BY COALESCE(d.time_of_day, a.time_of_day) order by coalesce(d.departures_per_time,0) - coalesce(a.arrivals_per_time,0) desc) net_departure_rank,
coalesce(a.arrivals_per_time,0) - coalesce(d.departures_per_time,0) as net_arrivals,
dense_rank () OVER(PARTITION BY COALESCE(d.time_of_day, a.time_of_day) order by coalesce(a.arrivals_per_time,0) - coalesce(d.departures_per_time,0) desc) net_arrival_rank
from departure_counts as d
full outer join arrival_counts as a
on d.start_station_id = a.end_station_id
and d.time_of_day = a.time_of_day
order by time_of_day, net_departure_rank
-- order by can be for arrival or departure rank and filtered further to just see mornings, evenings or other.
