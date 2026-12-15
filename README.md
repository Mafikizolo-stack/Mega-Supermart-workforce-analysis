# Mega-Supermart-workforce-analysis
RDAMP educational case study using supplied simulation data.
# Workforce-and-absenteeism
# Workforce composition and absenteeism review

RDAMP educational case study using supplied simulation data. Not a paid client engagement.

## Business problem
The executive team of a retail chain with 1,200 employees across 11 stores in Western Canada needed to know where absence is concentrated, how the workforce is structured by age and tenure, and which data issues must be fixed before decisions are made.

## Scope and my role
Data: 2025 HR snapshot, 1,200 employee records, 11 stores, 17 source columns.
Tools used: Databricks SQL for data-quality checks and analysis; PowerPoint and PDF for the report.
Role: Individual project. I did the data checks, analysis, charts and the executive report.

## Preview
![Dashboard preview](images/dashboard-preview.png)
[Replace the image path with a real file in your repository.]

## Data and preparation
Source: supplied RDAMP simulation file.
Two EmployeeIDs (ACE01142, ACE01153) were each shared by two different people. I kept all 1,200 rows and added a unique RecordID instead of dropping them as duplicates.
Two records had department labels that conflicted with their job title. Department was re-derived from job title, which matched one-to-one in the other 1,198 rows.
Two 2025 hires had missing absence values. I left them blank and excluded them from absence rates. I did not fill them with zero.
Absence rate is total absent hours divided by total scheduled hours (a weighted rate, not an average of individual rates).
50 employees sit above the 142 h IQR fence (maximum 720 h). I retained and flagged them, and used medians and weighted rates.
2025 hires carry full-year scheduled hours, so first-year absence rates are probably understated.

## Questions and method
How is the workforce composed and where is it structurally uneven?
What do age and tenure look like, and what exposure does that suggest?
How is absence distributed, and which groups differ?
Which risks, outliers and data problems need attention?

Methods: SQL aggregation, weighted absence rates, distribution and concentration analysis

## Findings
| Finding from my results | Evidence and scope | Why it matters |
**Finding from my results**
1. Absence is concentrated in a small group
2. Regina has the highest store absence rate, but it is a small store
3. Absence is higher among under-25s and first-year staff

**Evidence and scope**
1. The top 10% of employees (120 people) account for 36% of the 55,984 absent hours; company absence rate 2.5% (2025, all employees with recorded absence)
2. 5.1% of scheduled hours vs 2.5% company; 30 employees, 12 of whom were absent 80 h or more. Still 4.0% after removing its two largest absences
3. Under-25s 3.6% vs 2.2% to 2.5% in older bands; under 1 year of service 3.3% vs 2.0% for 10+ years. Spearman correlations with age (-0.06) and tenure (-0.12) are weak

**Why it matters**
1. Targeted case review is more likely to be useful than a storewide policy. This is a proposed review, not a tested result.
2. A rate on 30 people swings on a few individuals, so this is a reason to review, not a label on the store
3. Early-tenure support may be worth testing. Scheduled hours for 2025 hires are not pro-rated, so the first-year gap may be understated

## Recommendations (proposed, not implemented)
1. Review attendance records in Regina and Winnipeg Customer Service, separating long-term leave from short-term absence (Regional Operations with HR; 30 days).
2. Review the 215 employees with 80 h or more of absence, starting with the 50 above 142 h, to separate leave from possible data error (HR with store managers; 60 days).
3. Pilot 30/60/90-day check-ins for under-25 and first-year staff in Sales and Customer Service, and measure the effect before scaling.
4. Fix HR data: unique IDs, job-title coding, pro-rated scheduled hours, absence reason codes and termination dates (HRIS / People Analytics).

## Limitations
Annual snapshot only: no monthly trend, absence reasons or termination dates. Turnover risk is inferred from tenure, not measured.
Small stores and small store-department cells are unstable. Cells under 8 employees were blanked in the heatmap, which is a judgement call.
Statistical significance does not mean practical size: age and tenure correlations are weak.
Findings are analytical results from simulated data, not realised business impact.

## My contribution
Individual project. I wrote the SQL checks and analysis, produced the charts and wrote the report.

## How to reproduce or review
See reproduction steps. SQL is in sql/workforce_eda.sql. Raw data is not public.

## Credits and data access
Case provided through Realcare Data Analytics Mentorship Programme (RDAMP). No instructor solutions are included. Employee-level data is not available.

## Task 1 prompts to customise
- Workforce composition by department, role and store.
- Age and tenure patterns, absence distribution and data-quality findings.
- Explain missing absence, repeated IDs and exposure assumptions where they affect your analysis.
- Do not invent monthly trends from an annual snapshot or predict individual turnover.
