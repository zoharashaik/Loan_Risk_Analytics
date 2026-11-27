-- Loan Default Risk Analysis | MySQL 8 analysis queries
-- Every result matches the Power BI dashboard.
-- Rates use SUM(defaulted) / COUNT(*) instead of AVG(defaulted): MySQL rounds AVG to 4 decimals first,
-- which can push a value like 11.548 up to 11.6 after ROUND. This way the rounding is exact.
USE loan_risk;

-- Q1. Headline numbers
SELECT COUNT(*)                                         AS total_loans,
       SUM(defaulted)                                   AS defaulted_loans,
       ROUND(100 * SUM(defaulted) / COUNT(*), 1)                   AS default_rate_pct,
       SUM(loan_amount)                                 AS total_loan_value,
       SUM(CASE WHEN defaulted = 1 THEN loan_amount END) AS defaulted_loan_value,
       ROUND(100 * SUM(CASE WHEN defaulted = 1 THEN loan_amount END) / SUM(loan_amount), 1) AS pct_value_defaulted,
       ROUND(AVG(interest_rate), 1)                     AS avg_interest_rate
FROM loan_default;

-- Q2. Is the default rate stable across years?
SELECT YEAR(loan_date) AS loan_year,
       COUNT(*) AS loans,
       ROUND(100 * SUM(defaulted) / COUNT(*), 1) AS default_rate_pct
FROM loan_default
GROUP BY YEAR(loan_date)
ORDER BY loan_year;

-- Q3. Age: share of loans vs share of defaults
SELECT age_band,
       COUNT(*) AS loans,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)       AS share_of_loans_pct,
       SUM(defaulted) AS defaults,
       ROUND(100 * SUM(defaulted) / SUM(SUM(defaulted)) OVER (), 1) AS share_of_defaults_pct,
       ROUND(100 * SUM(defaulted) / COUNT(*), 1) AS default_rate_pct
FROM loan_banded
GROUP BY age_band
ORDER BY MIN(age);

-- Q4. Default rate by interest rate band
SELECT interest_band, COUNT(*) AS loans, ROUND(100 * SUM(defaulted) / COUNT(*), 1) AS default_rate_pct
FROM loan_banded
GROUP BY interest_band
ORDER BY MIN(interest_rate);

-- Q5. Default rate by income band
SELECT income_band, COUNT(*) AS loans, ROUND(100 * SUM(defaulted) / COUNT(*), 1) AS default_rate_pct
FROM loan_banded
GROUP BY income_band
ORDER BY MIN(income);

-- Q6. Default rate by time in current job
SELECT tenure_band, COUNT(*) AS loans, ROUND(100 * SUM(defaulted) / COUNT(*), 1) AS default_rate_pct
FROM loan_banded
GROUP BY tenure_band
ORDER BY MIN(months_employed);

-- Q7. Default rate by loan amount band
SELECT amount_band, COUNT(*) AS loans, ROUND(100 * SUM(defaulted) / COUNT(*), 1) AS default_rate_pct
FROM loan_banded
GROUP BY amount_band
ORDER BY MIN(loan_amount);

-- Q8. Co-signer effect
SELECT has_cosigner, COUNT(*) AS loans, ROUND(100 * SUM(defaulted) / COUNT(*), 1) AS default_rate_pct
FROM loan_default
GROUP BY has_cosigner;

-- Q9. Default rate by employment type, highest first
SELECT employment_type, COUNT(*) AS loans, ROUND(100 * SUM(defaulted) / COUNT(*), 1) AS default_rate_pct
FROM loan_default
GROUP BY employment_type
ORDER BY default_rate_pct DESC;

-- Q10. Age x interest rate matrix (the heat map)
SELECT age_band,
       ROUND(100 * SUM(CASE WHEN interest_band = '0-7%'   THEN defaulted END) / COUNT(CASE WHEN interest_band = '0-7%'   THEN 1 END), 1) AS `0-7%`,
       ROUND(100 * SUM(CASE WHEN interest_band = '7-13%'  THEN defaulted END) / COUNT(CASE WHEN interest_band = '7-13%'  THEN 1 END), 1) AS `7-13%`,
       ROUND(100 * SUM(CASE WHEN interest_band = '13-19%' THEN defaulted END) / COUNT(CASE WHEN interest_band = '13-19%' THEN 1 END), 1) AS `13-19%`,
       ROUND(100 * SUM(CASE WHEN interest_band = '19-25%' THEN defaulted END) / COUNT(CASE WHEN interest_band = '19-25%' THEN 1 END), 1) AS `19-25%`
FROM loan_banded
GROUP BY age_band
ORDER BY MIN(age);

-- Q11. Highest-risk vs lowest-risk age x interest segment, and the risk multiple
WITH seg AS (
    SELECT age_band, interest_band, COUNT(*) AS loans, 1.0 * SUM(defaulted) / COUNT(*) AS rate
    FROM loan_banded
    GROUP BY age_band, interest_band
)
SELECT
    (SELECT CONCAT(age_band, ' @ ', interest_band) FROM seg ORDER BY rate DESC LIMIT 1) AS highest_segment,
    (SELECT ROUND(100 * MAX(rate), 1) FROM seg)  AS highest_rate_pct,
    (SELECT CONCAT(age_band, ' @ ', interest_band) FROM seg ORDER BY rate ASC LIMIT 1)  AS lowest_segment,
    (SELECT ROUND(100 * MIN(rate), 1) FROM seg)  AS lowest_rate_pct,
    (SELECT ROUND(MAX(rate) / MIN(rate), 1) FROM seg) AS risk_multiple;

-- Q12. How risk stacks up, step by step (the High-Risk Segments table)
SELECT 1 AS step_no, 'All loans' AS step,
       COUNT(*) AS loans, ROUND(100 * SUM(defaulted) / COUNT(*), 1) AS default_rate_pct,
       SUM(loan_amount) AS loan_value,
       SUM(CASE WHEN defaulted = 1 THEN loan_amount END) AS defaulted_value
FROM loan_banded
UNION ALL
SELECT 2, 'Age 18-25', COUNT(*), ROUND(100 * SUM(defaulted) / COUNT(*), 1),
       SUM(loan_amount), SUM(CASE WHEN defaulted = 1 THEN loan_amount END)
FROM loan_banded WHERE age_band = '18-25'
UNION ALL
SELECT 3, '+ Income under 40K', COUNT(*), ROUND(100 * SUM(defaulted) / COUNT(*), 1),
       SUM(loan_amount), SUM(CASE WHEN defaulted = 1 THEN loan_amount END)
FROM loan_banded WHERE age_band = '18-25' AND income_band = 'Under 40K'
UNION ALL
SELECT 4, '+ Interest 19-25%', COUNT(*), ROUND(100 * SUM(defaulted) / COUNT(*), 1),
       SUM(loan_amount), SUM(CASE WHEN defaulted = 1 THEN loan_amount END)
FROM loan_banded WHERE age_band = '18-25' AND income_band = 'Under 40K' AND interest_band = '19-25%'
ORDER BY step_no;

-- Q13. Income x tenure matrix (the second heat map)
SELECT income_band,
       ROUND(100 * SUM(CASE WHEN tenure_band = 'Under 1 yr' THEN defaulted END) / COUNT(CASE WHEN tenure_band = 'Under 1 yr' THEN 1 END), 1) AS `Under 1 yr`,
       ROUND(100 * SUM(CASE WHEN tenure_band = '1-3 yrs'    THEN defaulted END) / COUNT(CASE WHEN tenure_band = '1-3 yrs'    THEN 1 END), 1) AS `1-3 yrs`,
       ROUND(100 * SUM(CASE WHEN tenure_band = '3-6 yrs'    THEN defaulted END) / COUNT(CASE WHEN tenure_band = '3-6 yrs'    THEN 1 END), 1) AS `3-6 yrs`,
       ROUND(100 * SUM(CASE WHEN tenure_band = '6+ yrs'     THEN defaulted END) / COUNT(CASE WHEN tenure_band = '6+ yrs'     THEN 1 END), 1) AS `6+ yrs`
FROM loan_banded
GROUP BY income_band
ORDER BY MIN(income);

-- Q14. Data quality checks: missing values and duplicate loan IDs
SELECT
    SUM(age IS NULL) + SUM(income IS NULL) + SUM(loan_amount IS NULL) + SUM(credit_score IS NULL)
  + SUM(months_employed IS NULL) + SUM(interest_rate IS NULL) + SUM(defaulted IS NULL)
  + SUM(loan_date IS NULL)                      AS missing_values,
    COUNT(*) - COUNT(DISTINCT loan_id)          AS duplicate_loan_ids,
    MIN(loan_date) AS first_loan_date,
    MAX(loan_date) AS last_loan_date
FROM loan_default;
