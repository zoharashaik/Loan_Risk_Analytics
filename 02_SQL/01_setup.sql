-- Loan Default Risk Analysis | MySQL setup
-- Run this whole file first, then import loan_default_clean.csv (see steps), then run 02_analysis_queries.sql

CREATE DATABASE loan_risk;
USE loan_risk;

DROP VIEW  IF EXISTS loan_banded;
DROP TABLE IF EXISTS loan_default;

CREATE TABLE loan_default (
    loan_id          VARCHAR(20) PRIMARY KEY,
    age              INT,
    income           INT,
    loan_amount      INT,
    credit_score     INT,   
    months_employed  INT,
    num_credit_lines INT,
    interest_rate    DECIMAL(5,2),
    loan_term        INT,
    dti_ratio        DECIMAL(4,2),
    education        VARCHAR(20),
    employment_type  VARCHAR(20),
    marital_status   VARCHAR(20),
    has_mortgage     VARCHAR(3),
    has_dependents   VARCHAR(3),
    loan_purpose     VARCHAR(20),
    has_cosigner     VARCHAR(3),
    defaulted        TINYINT,      -- 1 = defaulted, 0 = repaid
    loan_date        DATE
);

-- After importing the CSV, run the rest of this file.

-- A view that adds the same bands used in the Power BI report
CREATE VIEW loan_banded AS
SELECT
    l.*,
    CASE WHEN age <= 25 THEN '18-25'
         WHEN age <= 35 THEN '26-35'
         WHEN age <= 45 THEN '36-45'
         WHEN age <= 55 THEN '46-55'
         ELSE '56-69' END AS age_band,
    CASE WHEN interest_rate <= 7  THEN '0-7%'
         WHEN interest_rate <= 13 THEN '7-13%'
         WHEN interest_rate <= 19 THEN '13-19%'
         ELSE '19-25%' END AS interest_band,
    CASE WHEN income < 40000  THEN 'Under 40K'
         WHEN income < 70000  THEN '40K-70K'
         WHEN income < 100000 THEN '70K-100K'
         WHEN income < 130000 THEN '100K-130K'
         ELSE 'Above 130K' END AS income_band,
    CASE WHEN months_employed <= 12 THEN 'Under 1 yr'
         WHEN months_employed <= 36 THEN '1-3 yrs'
         WHEN months_employed <= 72 THEN '3-6 yrs'
         ELSE '6+ yrs' END AS tenure_band,
    CASE WHEN loan_amount < 50000  THEN 'Under 50K'
         WHEN loan_amount < 100000 THEN '50K-100K'
         WHEN loan_amount < 150000 THEN '100K-150K'
         WHEN loan_amount < 200000 THEN '150K-200K'
         ELSE 'Over 200K' END AS amount_band
FROM loan_default l;
