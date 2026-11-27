-- Loan Default Risk Analysis | Load the data into MySQL
-- Run 01_setup.sql first (it creates the table), then run this file.
--
-- Before running:
--   1. Run SHOW VARIABLES LIKE 'secure_file_priv';  to find the folder MySQL is allowed to read from.
--      On a default Windows install it is: C:\ProgramData\MySQL\MySQL Server 8.0\Uploads\
--   2. Copy loan_default_clean.csv into that folder.
--   3. If your folder is different, change the path below (use forward slashes).

USE loan_risk;

TRUNCATE TABLE loan_default;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/loan_default_clean.csv'
INTO TABLE loan_default
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(loan_id, age, income, loan_amount, credit_score, months_employed, num_credit_lines,
 interest_rate, loan_term, dti_ratio, education, employment_type, marital_status,
 has_mortgage, has_dependents, loan_purpose, has_cosigner, defaulted, @d)
SET loan_date = TRIM(REPLACE(@d, '\r', ''));

-- Check: this must return 255347
SELECT COUNT(*) AS rows_loaded FROM loan_default;
