-- IMPORTANT: This SQL file may crash due to two common issues: comments and missing semicolons.

-- Suggestions:
-- 1) Always end each SQL query with the usual semicolon terminator (not shown literally here to avoid breaking the parser)
-- 2) Ensure comments are well-formed:
--    - Use `--` for single-line comments only
--    - Avoid inline comments after queries
--    - Do not use `/* */` multi-line comments, as they may break execution

-- -----------------------------------------------
-- queries.sql
-- Complete each mission by writing your SQL query
-- directly below the corresponding instruction
-- -----------------------------------------------

;

SELECT * FROM regions;
SELECT * FROM species;
SELECT * FROM climate;
SELECT * FROM observations;


-- MISSION 1
-- I first tried a window function but a simple LIMIT after sorting is clearer here.
;

SELECT *
FROM observations
ORDER BY id
LIMIT 10;

-- MISSION 2
-- DISTINCT keeps the list tidy, and grouping felt overkill for this lookup.
;

SELECT DISTINCT region_id
FROM observations
ORDER BY region_id;


-- MISSION 3
-- COUNT + DISTINCT is more efficient than scanning a derived table of uniques.
;

SELECT COUNT(DISTINCT species_id) AS total_distinct_species
FROM observations;


-- MISSION 4
-- Preferred COUNT(*) over COUNT(id) because region_id is always present.
;

SELECT COUNT(*) AS observations_in_region_2
FROM observations
WHERE region_id = 2;


-- MISSION 5
-- Casting to DATE is unnecessary since the field already stores ISO dates.
;

SELECT COUNT(*) AS observations_on_1998_08_08
FROM observations
WHERE observation_date = '1998-08-08';


-- MISSION 6
-- Using ORDER BY instead of a MAX subquery keeps the full ranking visible.
;

SELECT region_id,
	   COUNT(*) AS total_observations
FROM observations
GROUP BY region_id
ORDER BY total_observations DESC;


-- MISSION 7
-- LIMIT 5 after sorting avoids maintaining a temp table for TOP-N logic.
;

SELECT species_id,
	   COUNT(*) AS times_recorded
FROM observations
GROUP BY species_id
ORDER BY times_recorded DESC
LIMIT 5;

-- MISSION 8
-- HAVING saves us from wrapping the aggregation inside a WHERE-ready CTE.
;

SELECT species_id,
	   COUNT(*) AS observation_count
FROM observations
GROUP BY species_id
HAVING observation_count < 5
ORDER BY observation_count ASC, species_id;

-- MISSION 9
-- I considered a window function for dense ranks, but a plain GROUP BY works.
;

SELECT observer,
			 COUNT(*) AS total_records
FROM observations
GROUP BY observer
ORDER BY total_records DESC, observer;


-- MISSION 10
-- Joining directly avoids creating an intermediary materialized view.
;

SELECT o.id AS observation_id,
			 o.region_id,
			 r.name  AS region_name,
			 o.observation_date
FROM observations AS o
JOIN regions AS r ON o.region_id = r.id
ORDER BY o.id;


-- MISSION 11
-- Same idea as Mission 10 but switching to the species dimension.
;

SELECT o.id           AS observation_id,
			 o.species_id,
			 s.scientific_name,
			 s.common_name
FROM observations AS o
JOIN species AS s ON o.species_id = s.id
ORDER BY o.id;


-- MISSION 12
-- Window functions keep only the per-region leader without brittle subqueries.
;

WITH ranked AS (
		SELECT r.name              AS region_name,
					 s.scientific_name   AS species_name,
					 COUNT(*)            AS total_records,
					 ROW_NUMBER() OVER (
							 PARTITION BY r.id
							 ORDER BY COUNT(*) DESC, s.scientific_name
					 ) AS rk
		FROM observations AS o
		JOIN regions AS r ON o.region_id = r.id
		JOIN species AS s ON o.species_id = s.id
		GROUP BY r.id, r.name, s.scientific_name
)
SELECT region_name,
			 species_name,
			 total_records
FROM ranked
WHERE rk = 1
ORDER BY total_records DESC;


-- MISSION 13
-- After testing a few approaches, a bare INSERT ... RETURNING turned out to be the most reliable here.
;

INSERT INTO observations (species_id,
													region_id,
													observer,
													observation_date,
													latitude,
													longitude,
													count)
SELECT 3,
			 2,
			 'analysis_demo',
			 '2024-12-01',
			 -33.8688,
			 151.2093,
			 2
WHERE NOT EXISTS (
		SELECT 1
		FROM observations
		WHERE observer = 'analysis_demo'
			AND observation_date = '2024-12-01'
)
RETURNING id,
			observer,
			observation_date,
			count;


-- MISSION 14
-- Direct UPDATE ... RETURNING works reliably, while wrapping it in a CTE caused syntax errors on SQLite.
;

UPDATE species
SET scientific_name = 'Ichthyophaga leucogaster'
WHERE scientific_name = 'Icthyophaga leucogaster'
RETURNING id, scientific_name;


-- MISSION 15
-- Same idea as Mission 14: keep it to a single DELETE ... RETURNING call for compatibility.
;

DELETE FROM observations
WHERE observer = 'analysis_demo'
	AND observation_date = '2024-12-01'
RETURNING id, observer, observation_date;
