# Insurance Claims Analysis (SQL)

## Question
What drives claim cost and fraud in auto insurance claims?
Claim payouts and fraud both cut directly into an insurer's profits, so
knowing which factors drive them helps decide where to focus reviews.

## Data
- Source: [Kaggle – Auto Insurance Claims Data](https://www.kaggle.com/datasets/buntyshah/auto-insurance-claims-data)
- 1,000 claims, 3 states; may be synthetic, so findings are directional
- Tools: MySQL, DBeaver, Excel, Power BI
- Fraud flag: each claim's `fraud_reported` value in the source data ('Y' or 'N') is converted to 1/0; the fraud rate for any group is the average of that flag (fraud claims ÷ total claims). This is fraud *as labeled in the dataset*, not independently confirmed.
## Data preparation
- Fixed a misspelled source column (policy_deductable → policy_deductible)
- Split the flat file into three tables (policies, incidents, claim_amounts)
  to practice working with data the way it's stored in real systems
- Missing values were coded as "?":
  - police_report_available: 343 missing (about a third of the data).
    Deleting them would have thrown away a third of the claims, so I kept
    them as "Unknown." Their fraud rate matched "No report," so I treated
    it as a possible data-capture issue.
  - collision_type: 178 "?" → not missing, just not applicable
    (all 94 theft + 84 parked car claims)
- Validated row counts after every join. While testing join behavior with a
  lookup table, my counts came back exactly double what I expected. I traced
  it to duplicate rows in the lookup table (I'd run the insert twice), rebuilt
  it, and the counts came back correct. Now I check row counts after every
  join, because a join can silently multiply rows without any error.
- Cross-checked key findings in Excel (pivot tables, XLOOKUP); results matched SQL.
## Schema
```mermaid
erDiagram
    POLICIES ||--|| INCIDENTS : "policy_number"
    POLICIES ||--|| CLAIM_AMOUNTS : "policy_number"
    POLICIES {
        string policy_number PK
        string policy_state
        int policy_deductible
        float policy_annual_premium
        int age
    }
    INCIDENTS {
        string policy_number FK
        string incident_type
        string incident_severity
        string police_report_available
        string collision_type
    }
    CLAIM_AMOUNTS {
        string policy_number FK
        int total_claim_amount
        int injury_claim
        int property_claim
        int vehicle_claim
        string fraud_reported
    }
```
The flat `claims` table (1,000 rows) was split into these three tables, linked one-to-one by `policy_number`. Only key columns are shown.
## Key query
Fraud rate by incident severity (Finding 1):
```sql
SELECT incident_severity,
       COUNT(*) AS claim_count,
       ROUND(AVG(CASE WHEN fraud_reported = 'Y' THEN 1 ELSE 0 END) * 100, 1) AS fraud_rate_pct
FROM claims
GROUP BY incident_severity
ORDER BY fraud_rate_pct DESC;
```
Averaging a 1/0 flag gives the share of claims marked as fraud in each group.
## Key findings
1. **Fraud concentrates in Major Damage claims:** 60.5% fraud rate
   vs. 6.7–12.9% for other severities. → Fraud reviews targeted at Major
   Damage claims would catch the most fraud per investigation.
2. **Collisions drive cost and fraud:** single- and multi-vehicle
   collisions are ~98% of claim dollars, with fraud rates of 29.0% and
   27.2% vs. 24.7% overall. → Fraud screening should focus on collisions
   rather than theft and parked car incidents, since that's where both the
   money and the fraud are.
3. **Missing police reports look like "no report":** 25.9% fraud
   (Unknown) vs. 25.1% (No) vs. 22.9% (Yes). → Missing values may be cases
   where no report was filed and nothing was recorded. Worth confirming
   with the claims team.
4. **Typical claims cluster at ~$49k–$66k:** the middle third of claims
   spans only ~$16k, vs. ~$49k for the lower and upper thirds.
   → Gives a benchmark for a "normal" claim, so unusually small or large
   claims stand out.
5. **No meaningful effect from state or deductible:** state fraud rates
   22.8–25.9%; average claims $51.6k–$54.0k across deductibles.
   → There's no strong case here for state-specific fraud rules or different thresholds by deductible.
   
## Dashboard
![Claims dashboard](dashboard.png)
Built in Power BI: cleaned the raw CSV in Power Query (removed an empty column,
fixed a misspelled field, set column types, relabeled "?" values) and wrote DAX
measures for total claims, fraud claims, and fraud rate. All figures match the
SQL and Excel results.

## Limitations
The data is about 1,000 claims across only three states, and it may be
synthetic, so I'd treat the findings as directional. A larger sample would
make small differences, like the state fraud rates, more reliable. On the data side, I'd also need input from the claims team to know if blank police reports mean no report was filed or if it's just a logging gap.

## Next steps
- Test whether severity and incident type predict fraud in a larger, real dataset
- Apply the same approach to a healthcare claims project

## How to run
1. Import `insurance_claims.csv` into MySQL as table `claims`
2. Run `01_setup.sql`
3. Run `02_data_quality.sql`
4. Run `03_findings.sql`
