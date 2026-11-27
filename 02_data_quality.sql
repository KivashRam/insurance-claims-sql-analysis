-- 02_data_quality.sql
-- Data quality checks run before analysis.

-- 1. Missing values: the source codes missing values as '?' instead of NULL
SELECT
  SUM(police_report_available = '?') AS missing_police_report,
  SUM(property_damage = '?')         AS missing_property_damage,
  SUM(collision_type = '?')          AS missing_collision_type
FROM claims;
-- Decision: '?' kept as its own 'Unknown' group (see Finding 4), not excluded,
-- since ~1/3 of police-report values are missing. 
-- Result: 343 missing police report, 360 missing property damage, 
-- 178 collision type - 94 theft + 84 parked car

-- Checking missing collision type 
SELECT incident_type, COUNT(*)
FROM claims
WHERE collision_type = '?'
GROUP BY incident_type;
-- collision_type '?' = not applicable (non-collision incidents), not true missing data

-- 2. Join validation test
-- Deliberately incomplete lookup table (Total Loss omitted) to test join behavior
DROP TABLE IF EXISTS severity_lookup;
CREATE TABLE severity_lookup (
  severity VARCHAR(50),
  severity_rank INT
);
INSERT INTO severity_lookup VALUES
('Trivial Damage', 1),
('Minor Damage', 2),
('Major Damage', 3);

-- INNER JOIN: silently returns fewer rows
SELECT COUNT(*) AS inner_join_rows
FROM incidents i
JOIN severity_lookup s ON i.incident_severity = s.severity;

-- LEFT JOIN: keeps all 1000
SELECT COUNT(*) AS left_join_rows
FROM incidents i
LEFT JOIN severity_lookup s ON i.incident_severity = s.severity;
-- Result: INNER = 720, LEFT = 1000 -> 280 rows lost with no error.
-- Finding 8 (anti-join) identifies exactly which rows go missing.

