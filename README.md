# Loan Default Risk Analysis

A five-page Power BI report and a MySQL analysis of 255,347 loans (2013-2018). It shows which borrower and loan characteristics go with default, and how those risks stack up in the riskiest segment.

**Tools:** Power BI | DAX | MySQL | SQL (CTEs, window functions) | Data cleaning
**Data:** Loan Default dataset, 255,347 loans, 19 fields

![Executive Summary](05_IMAGES/01_executive_summary.png)

---

## Business questions

1. What is the overall default rate, and is it stable over time?
2. Which borrower and loan characteristics go with higher default?
3. Which factor separates risky borrowers from safe ones the most?
4. Where do risks combine, and how much money is in that segment?

---

## Key findings

**Overall**
- **11.6%** of loans defaulted (29,653 of 255,347). That is **13.2% of loan value** (4.29bn of 32.6bn).
- The default rate was stable from 2013 to 2018, between 11.5% and 11.7% each year. So the risk comes from the borrower and the loan, not from the year.

**What goes with default**
- **Age:** borrowers aged 18-25 are 15.3% of loans but **27.3% of defaults**. Their default rate is 20.8%, against 5.5% at ages 56-69.
- **Interest rate:** default rises from **6.4%** at 0-7% interest to **17.4%** at 19-25%.
- **Income:** **19.0%** default under 40K, against 8.9% above 130K.
- **Job tenure:** **16.9%** default under 1 year in the job, against 8.5% after 6+ years.
- **Loan amount:** **8.1%** under 50K, rising to **15.8%** over 200K.
- **Employment type:** unemployed 13.6%, full-time 9.5%.
- **Co-signer:** 10.4% with one, 12.9% without.
- **Credit score is a weak signal in this data:** 12.5% for Poor against 9.8% for Exceptional.

**Which factor matters most.** I ranked 11 factors by the gap between their highest and lowest group. **Age (15.3 points), interest rate (11.0), income (10.1) and job tenure (8.4)** separate risky from safe borrowers the most. Credit score (2.7 points) is near the bottom.

**Where risks combine**
- Highest-risk segment: ages 18-25 at 19-25% interest, **31.1%** default. Lowest: ages 56-69 at 0-7% interest, **2.9%**. That is **10.9 times** higher.
- Risk stacks step by step: 11.6% overall, 20.8% for ages 18-25, 31.4% adding income under 40K, and **42.9%** adding interest of 19-25%.
- That last segment is **1,870 loans worth 239M, of which 117M defaulted.**

---

## Report pages

| Page | What it shows |
|---|---|
| Executive Summary | Headline numbers and default by age, interest rate, income and employment type |
| Risk Drivers | Default by job tenure, credit score, co-signer, marital status, loan purpose, credit lines and loan amount |
| Risk Ranking | All factors ranked on one scale |
| High-Risk Segments | Two heat maps, the step-by-step risk stack, and loan value at each step |
| Key Insights | Findings, recommendations, and the method and limitations |

![Risk Drivers](05_IMAGES/02_risk_drivers.png)
![Risk Ranking](05_IMAGES/03_risk_ranking.png)
![High-Risk Segments](05_IMAGES/04_high_risk_segments.png)
![Key Insights](05_IMAGES/05_key_insights.png)

---

## Data model

![Data model](05_IMAGES/06_data_model.png)

One fact table (`Loan_default`) connected to a date table, plus helper tables for the Risk Ranking and Risk Stack visuals and one table for all measures. The model is deliberately simple because the data has a single transaction table.

---

## SQL analysis (MySQL)

The same numbers are reproduced in SQL, and each query result matches the dashboard.

| File | What it does |
|---|---|
| `sql/00_load_data.sql` | Loads the cleaned CSV into MySQL with `LOAD DATA INFILE` |
| `sql/01_setup.sql` | Creates the table and the `loan_banded` view that adds the age, interest, income, tenure and loan-amount bands |
| `sql/02_analysis_queries.sql` | 14 queries: headline numbers, default by year, age, interest, income, tenure, loan amount, co-signer and employment type, two heat maps, highest and lowest segment with the risk multiple, the risk stack with loan value, and data-quality checks |

**SQL techniques used:** CASE bands in a view, window functions (`SUM() OVER ()`) for share of loans and share of defaults, a CTE for the highest- and lowest-risk segments, `UNION ALL` for the step-by-step risk stack, and conditional aggregation for the heat maps.

![SQL result: the step-by-step risk stack](05_IMAGES/q12_risk_stack.png)

**How to run:** run `01_setup.sql`, import the data with `00_load_data.sql`, then run the queries in `02_analysis_queries.sql`.

---

## Data cleaning log

| # | Problem found | What I did | Why it matters |
|---|---|---|---|
| 1 | The date column is named "Loan Date (DD/MM/YYYY)", but the values are **month first** (10/15/2018 is 15 October 2018) | Converted every value to a proper date (YYYY-MM-DD) | Reading it as day-first would give wrong months and fail on dates like 15/10 |
| 2 | Column names had spaces and brackets | Renamed all columns to lowercase with underscores (for example `loan_amount`, `months_employed`) | Works in SQL without quoting |
| 3 | Needed to know if the data was complete | Checked for blanks and duplicate loan IDs: **0 missing values, 0 duplicates** | The 255,347 rows can be used as they are |
| 4 | Age, interest rate, income, job tenure and loan amount are continuous numbers | Grouped them into bands using the same boundaries in Power BI and SQL (for example age 18-25, 26-35; interest 0-7%, 7-13%, 13-19%, 19-25%) | Both tools give identical results |
| 5 | MySQL `AVG()` rounds to 4 decimals before my `ROUND()`, so 11.548% showed as 11.6% | Calculated rates as `SUM(defaulted) / COUNT(*)` | Rounding is exact and matches the dashboard (11.5%) |
| 6 | The Risk Ranking chart needs one number per factor | Calculated the gap between the highest and lowest group for each factor and stored it in a small table | The chart shows all factors on one scale |

---

## Key DAX measures

```
Default Rate %      = DIVIDE([Default Loans], [Total Loans])
Share of Loans      = share of the selected loans in each group (ALLSELECTED)
Share of Defaults   = share of the selected defaults in each group (ALLSELECTED)
Risk Multiple       = highest segment default rate / lowest segment default rate
Risk Stack Rate     = SWITCH on the step number, adding one filter at each step
Defaulted Loan Value = [Share of Loan Value Defaulted] * [Total Loan Amount]
```

---

## Limitations

- **The data looks like sample data.** Interest rates average about 13.5% in every credit, age and income group, and default rates are very flat across years. Findings describe patterns in this data, not a real lender's portfolio.
- **The results show associations, not causes.** High interest goes with higher default, but the data does not show that interest causes it.
- **The Risk Ranking gaps are fixed values** calculated for all loans. That chart does not change when you use the slicers.
- **The highest-risk segment (42.9%) rests on 1,870 loans**, a smaller sample than the overall figures.
- **Age is used for analysis only.** Lenders may be legally restricted from using age in credit decisions.

---

## Files

```
loan-default-risk-analysis/
├── Loan_Default_Risk_Dashboard.pbix
├── Loan_Default_Risk_Dashboard.pdf
├── README.md
├── sql/
│   ├── 00_load_data.sql
│   ├── 01_setup.sql
│   └── 02_analysis_queries.sql
├── data/
│   └── loan_default_clean.csv
└── 05_IMAGES/
    ├── (five page screenshots and the model picture)
    └── (14 SQL query result screenshots, q01 to q14)
```

## How to open it

Download the `.pbix` file and open it in **Power BI Desktop** (free). The PDF shows all five pages without installing anything.

---

*Built by S.Zohara | [LinkedIn](https://www.linkedin.com/in/shaik-zohara-25995231b/)*
