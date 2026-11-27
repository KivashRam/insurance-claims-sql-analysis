

-- FINDING 1: Fraud rate by incident severity 
SELECT incident_severity,
       COUNT(*) AS claim_count,
       ROUND(AVG(CASE WHEN fraud_reported = 'Y' THEN 1 ELSE 0 END) * 100, 1) AS fraud_rate_pct
FROM claims
GROUP BY incident_severity
ORDER BY fraud_rate_pct DESC;

-- RESULT: Major Damage = 60.5% fraud (n=276); others range 6.7%–12.9% (n=90,280,354)
-- WHY IT MATTERS: Fraud is concentrated in Major Damage claims, so routing
--   them to extra fraud review would focus investigators where they can have maximum impact

-- FINDING 2: Share of claim dollars + fraud rate by incident type
WITH t AS (
  SELECT incident_type,
         SUM(total_claim_amount) AS type_total,
         AVG(CASE WHEN fraud_reported = 'Y' THEN 1 ELSE 0 END) * 100 AS fraud_rate
  FROM claims
  GROUP BY incident_type
)
SELECT incident_type,
       ROUND(type_total * 100 / SUM(type_total) OVER (), 1) AS share_of_dollars_pct,
       ROUND(fraud_rate, 1) AS fraud_rate_pct
FROM t
ORDER BY share_of_dollars_pct DESC;
-- Collisions cover 49.2% and 48.9% share with fraud rates at 29% and 27.2% compared to overall of 24.7%
-- however theft and parked car which make up the 1.8% share together have a fraud rate of 8.5% and 9.5%
-- single and multi car collisions carry the highest concentration for fraud and cost, 
-- fraud screening carried out on collisions would cover the most at risk costs shown by 
-- overall fraud rate being lower than both collision rates at 24.7%

-- FINDING 3: Overall fraud rate (compare finding 2's rates to this)
SELECT ROUND(AVG(CASE WHEN fraud_reported = 'Y' THEN 1 ELSE 0 END) * 100, 1) AS overall_fraud_pct
FROM claims;
-- Overall fraud rate is 24.7 

-- FINDING 4: Police report status, with '?' as Unknown
SELECT CASE WHEN police_report_available = '?' THEN 'Unknown'
            ELSE police_report_available END AS police_report,
       COUNT(*) AS claim_count,
       ROUND(AVG(CASE WHEN fraud_reported = 'Y' THEN 1 ELSE 0 END) * 100, 1) AS fraud_rate_pct
FROM claims
GROUP BY police_report
ORDER BY fraud_rate_pct DESC;
-- The count for police reports recorded as '?' is equal to those reported no at 343 with fraud rates of 25.9%
-- for unknown and 25.1% for 'NO', those recorded yes had a claim count of 314 and fraud rate of 22.9% 
-- missing reports act similar to 'NO' report, should be treated as data capture issue not fraud indicator


-- FINDING 5: Average claim by deductible
SELECT policy_deductible, COUNT(*) AS claim_count,
       ROUND(AVG(total_claim_amount), 0) AS avg_claim
FROM claims
GROUP BY policy_deductible
ORDER BY policy_deductible;
-- The deductibles claim counts are similar in magnitude at 342, 351, and 307 
-- their average claim size are also close in magnitude at 52832, 51610, 54001 
-- showing that the average claim size shows no meaningful relationship with the deductible size 

-- FINDING 6: Fraud rate by state
SELECT policy_state, COUNT(*) AS claim_count,
       ROUND(AVG(CASE WHEN fraud_reported = 'Y' THEN 1 ELSE 0 END) * 100, 1) AS fraud_rate_pct
FROM claims
GROUP BY policy_state
ORDER BY fraud_rate_pct DESC;
-- All three states have similar claim sample size at 352, 310, 338 and 
-- fraud rates are close in magnitude from 22.8-25.9% 
-- indicating that fraud rate shows no meaningful relationship with state, no state specific fraud action justified 


-- FINDING 7: Equal-count claim-size bins (NTILE)
WITH b AS (
  SELECT total_claim_amount,
         NTILE(3) OVER (ORDER BY total_claim_amount) AS bin
  FROM claims
)
SELECT bin, COUNT(*) AS claim_count,
       MIN(total_claim_amount) AS min_claim, MAX(total_claim_amount) AS max_claim
FROM b
GROUP BY bin
ORDER BY bin;
-- When splitting into equal sample size bins, the range of values for claims are not evenly distributed 
-- b1 - 100-49390, b2 49400-65560, b3 65780-114920, about $49k / $16k / $49k 
-- typical claims cluster around 49k-66k providing a good benchmark for 
-- outliers from the normal range


-- FINDING 8: Rows an INNER JOIN would silently drop (anti-join)
SELECT i.incident_severity, COUNT(*) AS unmatched_rows
FROM incidents i
LEFT JOIN severity_lookup s ON i.incident_severity = s.severity
WHERE s.severity IS NULL
GROUP BY i.incident_severity;
-- Validation check: with an incomplete lookup table, an INNER JOIN would silently drop 280 Total Loss claims
-- the LEFT JOIN anti-JOIN catches them