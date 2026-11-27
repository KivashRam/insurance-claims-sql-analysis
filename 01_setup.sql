-- 01_setup.sql
-- Data: Kaggle "Auto Insurance Claims Data" (insurance_claims.csv), 1,000 rows
-- Imported via DBeaver CSV import into table `claims`; empty column _c39 skipped.

-- Key check: policy_number uniquely identifies each claim
SELECT COUNT(*), COUNT(DISTINCT policy_number) FROM claims;

-- Fix source misspelling (Run once on fresh import)
ALTER TABLE claims RENAME COLUMN policy_deductable TO policy_deductible;

DROP TABLE IF EXISTS policies;
CREATE TABLE policies AS
SELECT policy_number, age, months_as_customer, policy_state, policy_bind_date,
       policy_deductible, policy_annual_premium, insured_occupation, policy_csl,
       umbrella_limit, insured_zip, insured_sex, insured_education_level,
       insured_hobbies, insured_relationship
FROM claims;

DROP TABLE IF EXISTS incidents;
CREATE TABLE incidents AS
SELECT policy_number, incident_date, incident_type, incident_severity, incident_state,
       witnesses, police_report_available, auto_model, auto_make, auto_year,
       bodily_injuries, property_damage, number_of_vehicles_involved,
       incident_hour_of_the_day, incident_location, incident_city,
       authorities_contacted, collision_type
FROM claims;

DROP TABLE IF EXISTS claim_amounts;
CREATE TABLE claim_amounts AS
SELECT policy_number, `capital-gains`, `capital-loss`, total_claim_amount,
       injury_claim, property_claim, vehicle_claim, fraud_reported
FROM claims;

-- Verify: each should return 1000
SELECT COUNT(*) FROM policies;
SELECT COUNT(*) FROM incidents;
SELECT COUNT(*) FROM claim_amounts;