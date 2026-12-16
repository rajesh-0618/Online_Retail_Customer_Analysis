# Online Retail II: Data Cleaning & Customer Analysis

Data quality audit and customer segmentation of about 1 million retail transaction lines, using **Python, SQL Server and Excel**.

## Business Problem
Raw transaction data is rarely ready for analysis. This project asks:
1. What data quality problems exist, how big are they, and how should each be handled?
2. After cleaning, who are the valuable customers and how often do customers come back?

## Dataset
- **Online Retail II** (UCI Machine Learning Repository): transactions from a UK-based online gift retailer, Dec 2009 to Dec 2011.
- Source: https://archive.ics.uci.edu/dataset/502/online+retail+ii
- Licence: CC BY 4.0 (credit: Daqing Chen).
- 1,067,371 raw rows.
- The raw data is not included in this repo. Please download it from the link above and place it at `Dataset/raw/online_retail_II.xlsx`.
- All amounts are in pounds (£).

## Tools
| Tool                  | Used for                                                                              |
|-----------------------|---------------------------------------------------------------------------------------|
| Python (pandas)       | Loading both Excel sheets, combining them, loading into SQL Server                    |
| SQL Server (SSMS)     | Profiling, de-duplication, cleaning rules, analysis (CTEs, window functions, `NTILE`) |
| Excel                 | Issue log, before/after summary, PivotTable validation, XLOOKUP                       |

## Methodology
1. **Load (Python):**
   - read both sheets (2009-2010 and 2010-2011) and combined them into one table
   - renamed columns to simple names
   - converted customer ID to clean text and kept blanks as NULL
   - loaded the data into SQL Server as `raw_sales`
2. **Profile (SQL):** counted each data quality problem in the raw data (`SQL/01_profile.sql`).
3. **Clean (SQL):** applied documented rules to build `clean_sales` (`SQL/02_cleaning.sql`):
   - removed exact duplicate rows, keeping one copy with `ROW_NUMBER()`
   - moved cancelled invoices (start with "C") to a separate table
   - removed quantity <= 0 and price <= 0
   - kept only real product codes (stock code starts with a digit)
4. **Log issues (Excel):** recorded each problem with its count, severity, action taken and escalation status.
5. **Analyse (SQL):** (`SQL/03_analysis.sql`)
   - monthly revenue, orders and customers
   - repeat purchase rate
   - top 10 customers by revenue
   - RFM customer segmentation with `NTILE(5)` and a CTE
6. **Validate (Excel):** compared SQL totals with PivotTables and matched customer segments to transactions with `XLOOKUP`.

## Data Quality Issues Found
Each check is counted separately, so the counts overlap (for example, cancelled invoices usually have negative quantities).

| ID    | Issue                                          | Records | % of raw rows | Severity | Action                                                           |
|-------|------------------------------------------------|---------|---------------|----------|------------------------------------------------------------------|
| DQ-01 | Exact duplicate rows (extra copies)            | 34,335  | 3.22%         | Medium   | Kept one copy using `ROW_NUMBER()` |
| DQ-02 | Cancelled invoices (start with "C")            | 19,494  | 1.83%         | Medium   | Moved to a separate table, excluded from sales |
| DQ-03 | Quantity <= 0                                  | 22,950  | 2.15%         | High     | Excluded |
| DQ-04 | Price <= 0                                     | 6,207   | 0.58%         | High     | Excluded, **escalate** to confirm whether these are adjustments |
| DQ-05 | Missing customer ID                            | 243,007 | 22.77%        | High     | Kept for revenue totals, excluded from customer analysis, **escalate** (business decision) |
| DQ-06 | Non-product codes (POST, M, BANK CHARGES etc.) | 6,093   | 0.57%         | Low      | Excluded |
| DQ-07 | Missing description                            | 4,382   | 0.41%         | Low      | No action, not used in analysis |

## Cleaning Result
**1,067,371 raw rows reduced to 1,003,214 clean rows (64,157 removed, 6.01%).**

## Screenshots
**Issue Log**
![Issue Log](Screenshots-Excel/Issue%20Log.jpg)

**Before and After Cleaning**
![Before After](Screenshots-Excel/Before_After.jpg)

**Validation: December 2010 revenue (SQL = Excel)**
![Monthly Pivot](Screenshots-Excel/Monthly_Pivot%28validation%29.jpg)

**Segment Check with XLOOKUP**
![Segment Check](Screenshots-Excel/Segment_Check%28XLOOKUP%29.jpg)

## Key Findings
- **Missing customer IDs:** 22.77% of raw rows have no customer ID. In December 2010 these rows were 27.1% of revenue, so a large part of revenue cannot be linked to a customer.
- **Customers analysed:** 5,852 customers with a known ID.
- **Repeat purchase rate:** [X]% of customers placed more than one order.
- **Customer concentration:** the **Champions** segment is 21.4% of customers (1,255) but **67.7%** of customer revenue (£11.5M of £17.1M).
- **At-risk value:** 932 "At Risk (high value)" customers (15.9% of customers) have generated £1.68M, 9.8% of customer revenue, but haven't bought recently.
- **Trend:** [add one sentence from the monthly revenue query, for example the peak month].
- **Top customer:** [customer ID] generated £[X].

## Customer Segments (RFM)
Customers were scored 1 to 5 on Recency, Frequency and Monetary value with `NTILE(5)` and grouped by rule.

| Segment                | Customers | Revenue | % of revenue |
|------------------------|-----------|---------|--------------|
| Champions              | 1,255     | £11.55M | 67.7%        |
| Loyal                  | 1,323     | £2.63M  | 15.4%        |
| At Risk (high value)   | 932       | £1.68M  | 9.8%         |
| Lapsed                 | 1,410     | £0.54M  | 3.2%         |
| New / Recent           | 510       | £0.44M  | 2.6%         |
| Needs Attention        | 422       | £0.23M  | 1.3%         |

## Recommendations
1. **Protect Champions:** they carry two-thirds of customer revenue, so give them early access and loyalty rewards.
2. **Win back At Risk customers:** run a targeted re-engagement campaign for the 932 high-value customers who stopped buying.
3. **Fix customer ID capture:** nearly a quarter of rows have no customer ID, so make it a required field at checkout.
4. **Review zero and negative prices:** confirm with finance whether they are adjustments or errors (DQ-04).

## Limitations
- Data is from 2009 to 2011, so it's a historical case, not current retail behaviour.
- December 2011 is a partial month and should not be compared with full months.
- Cancelled invoices were excluded, not netted against sales, so revenue is gross of returns.
- Customer analysis excludes rows with no customer ID.
- RFM segments are relative (quintile based) and the segment rules are my own.

## Repository Structure
```
Online_Retail_Customer_Analysis/
│
├── Dataset/
│   └── raw/
│       └── online_retail_II.xlsx   (excluded from GitHub)
│
├── Excel/
│   └── retail_data_quality.xlsx
│
├── Python/
│   └── 01_load_data.ipynb
│
├── SQL/
│   ├── 01_profile.sql
│   ├── 02_cleaning.sql
│   └── 03_analysis.sql
│
├── Screenshots-Excel/
│   ├── Before_After.jpg
│   ├── Issue Log.jpg
│   ├── Monthly_Pivot(validation).jpg
│   ├── Segment_Check(XLOOKUP).jpg
│   ├── tblDec2010.jpg
│   └── tblRFM.jpg
│
├── .gitignore
└── README.md
```

## Author
Tamminaina Rajesh | [LinkedIn](https://www.linkedin.com/in/rajesh-tamminaina-809a34256/) | rajeshthamminaina6@gmail.com
