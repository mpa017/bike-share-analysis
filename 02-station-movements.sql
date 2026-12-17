-- OBJECTIVE:
-- Analyse bike-share station activity to identify
-- stations with the highest net departures.
--
-- METHOD:
-- 1. Aggregate total departures by starting station.
-- 2. Aggregate total arrivals by ending station.
-- 3. Join the two summaries using station IDs.
-- 4. Calculate net departures (starts - ends).
--
-- BUSINESS PURPOSE:
-- Combine station-level departure and arrival totals.
-- Calculate net departures to identify potential
-- redistribution opportunities.

-- isolate data from the table to identify all of the starting points and how many departures leave from there.
WITH start_counts AS (
  SELECT
    start_station_id,
    ANY_VALUE(start_station_name) AS name,
    COUNT(*) AS total_starts
  FROM `bigquery-public-data.san_francisco_bikeshare.bikeshare_trips`
  GROUP BY start_station_id
),
-- isolate data from the table to identify all of the end points and how many arrivals go into there.
end_counts AS (
  SELECT
    end_station_id,
    COUNT(*) AS total_ends
  FROM `bigquery-public-data.san_francisco_bikeshare.bikeshare_trips`
  GROUP BY end_station_id
)
-- pick up the name of each station and applicable departures and arrivals from the station.
SELECT
  start_counts.name,
  start_counts.total_starts,
  COALESCE(end_counts.total_ends, 0) AS total_ends,
  start_counts.total_starts - COALESCE(end_counts.total_ends, 0) AS net_departures
FROM start_counts
LEFT JOIN end_counts
  ON start_counts.start_station_id = end_counts.end_station_id
order by net_departures DESC
LIMIT 20;
