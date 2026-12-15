select * from `realcare`.`project`.`ace_raw`;

-- Workforce & Absenteeism EDA

-- 1. Data quality checks

-- 1.1 How many rows, and how many different employee IDs?
-- If these two numbers differ, some IDs are used more than once.
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT EmployeeID) AS different_ids
from `realcare`.`project`.`ace_raw`;


-- 1.2 Missing values (COUNT(*) counts all rows, COUNT(column) skips blanks)
SELECT COUNT(*) - COUNT(Gender)       AS missing_gender,
       COUNT(*) - COUNT(AbsentHours)  AS missing_absent_hours,
       COUNT(*) - COUNT(AbsenceRate)  AS missing_absence_rate
from `realcare`.`project`.`ace_raw`;


-- 1.3 Which IDs are used more than once?
SELECT EmployeeID, COUNT(*) AS times_used
from `realcare`.`project`.`ace_raw`
GROUP BY EmployeeID
HAVING COUNT(*) > 1;


-- 1.4 Look at the two shared IDs: they belong to different people
SELECT EmployeeID, StoreID, JobTitle, Gender, AgeYears, HireDate
from `realcare`.`project`.`ace_raw`
WHERE EmployeeID IN ('ACE01142', 'ACE01153')
ORDER BY EmployeeID;


-- 1.5 Department spelling check: 'sales' and 'Customer service' should not exist
SELECT Department, COUNT(*) AS employees
from `realcare`.`project`.`ace_raw`
GROUP BY Department
ORDER BY Department;


-- 1.6 Do job titles sit in the right department? Each title should appear in ONE department.
SELECT JobTitle, Department, COUNT(*) AS employees
from `realcare`.`project`.`ace_raw`
GROUP BY JobTitle, Department
ORDER BY JobTitle;


-- 1.7 Outliers: the biggest absences. The usual "outlier line" for this data is 142 hours.
SELECT EmployeeID, StoreID, Department, JobTitle, ScheduledHours2025, AbsentHours
from `realcare`.`project`.`ace_raw`
WHERE AbsentHours > 142
ORDER BY AbsentHours DESC;


-- 1.8 How many employees are above that line?
SELECT COUNT(*) AS employees_above_142_hours
from `realcare`.`project`.`ace_raw`
WHERE AbsentHours > 142;


-- 1.9 Very young employees in manager / supervisor roles (under 21)
SELECT JobTitle, COUNT(*) AS employees_under_21
from `realcare`.`project`.`ace_raw`
WHERE AgeYears < 21
  AND (JobTitle LIKE '%Manager%' OR JobTitle LIKE '%Supervisor%' OR JobTitle LIKE '%Business Partner%')
GROUP BY JobTitle
ORDER BY employees_under_21 DESC;


-- 1.10 People hired in 2025 still have a full year of scheduled hours (not pro-rated)
SELECT HireDate, EmploymentType, ScheduledHours2025, AbsentHours
from `realcare`.`project`.`ace_raw`
WHERE EmployeeID = 'ACE00201';


-- 2. Cleaned tables (views)
-- department taken from job title, blank gender -> 'Not recorded', age and tenure groups added.
-- `ace_clean` has all 1,200 employees. `ace_abs` has the 1,198 with absence data (used for absence results).


CREATE OR REPLACE VIEW `realcare`.`project`.`ace_clean` AS
SELECT
  EmployeeID, StoreID, City, Province, BusinessUnit, Division,
  -- Department is rebuilt from the job title, which fixes the 2 wrongly labelled rows
  CASE
    WHEN JobTitle IN ('Sales Associate', 'Senior Sales Associate', 'Sales Supervisor') THEN 'Sales'
    WHEN JobTitle IN ('Inventory Clerk', 'Stock Associate', 'Inventory Supervisor') THEN 'Inventory'
    WHEN JobTitle IN ('Customer Service Associate', 'Customer Service Supervisor', 'Returns Specialist') THEN 'Customer Service'
    WHEN JobTitle IN ('Operations Coordinator', 'Store Operations Supervisor') THEN 'Operations'
    WHEN JobTitle IN ('Store Manager', 'Assistant Store Manager') THEN 'Management'
    WHEN JobTitle IN ('HR Business Partner', 'HR Coordinator') THEN 'Human Resources'
  END AS Department,
  JobTitle,
  -- Blank gender becomes 'Not recorded'
  COALESCE(Gender, 'Not recorded') AS Gender,
  HireDate, AgeYears, LengthOfServiceYears, EmploymentType, ScheduledHours2025,
  AbsentHours,
  -- Age groups
  CASE
    WHEN AgeYears < 25 THEN '1. Under 25'
    WHEN AgeYears < 35 THEN '2. 25-34'
    WHEN AgeYears < 45 THEN '3. 35-44'
    WHEN AgeYears < 55 THEN '4. 45-54'
    ELSE '5. 55+'
  END AS AgeGroup,
  -- Length of service groups
  CASE
    WHEN LengthOfServiceYears < 1 THEN '1. Under 1 year'
    WHEN LengthOfServiceYears < 3 THEN '2. 1 to 3 years'
    WHEN LengthOfServiceYears < 5 THEN '3. 3 to 5 years'
    WHEN LengthOfServiceYears < 10 THEN '4. 5 to 10 years'
    ELSE '5. 10+ years'
  END AS TenureGroup,
  -- Is this person a supervisor? (1 = yes, 0 = no)
  CASE WHEN JobTitle LIKE '%Supervisor%' THEN 1 ELSE 0 END AS IsSupervisor
from `realcare`.`project`.`ace_raw`;


-- Employees with absence data only (the 2 blanks are left out, not counted as zero)
CREATE OR REPLACE VIEW `realcare`.`project`.`ace_abs` AS
SELECT *
FROM `realcare`.`project`.`ace_clean`
WHERE AbsentHours IS NOT NULL;

-- Check: should show 1200, 1198 and 6 departments
SELECT (SELECT COUNT(*) FROM `realcare`.`project`.`ace_clean`) AS clean_rows,
       (SELECT COUNT(*) FROM `realcare`.`project`.`ace_abs`) AS rows_with_absence,
       (SELECT COUNT(DISTINCT Department) FROM `realcare`.`project`.`ace_clean`) AS departments;


-- ## 3. Descriptive statistics

-- 3.1 Age: smallest, average, middle value (median), largest
SELECT MIN(AgeYears) AS youngest,
       ROUND(AVG(AgeYears), 1) AS average_age,
       MEDIAN(AgeYears) AS median_age,
       MAX(AgeYears) AS oldest
FROM `realcare`.`project`.`ace_clean`;


-- 3.2 Length of service (years)
SELECT MIN(LengthOfServiceYears) AS shortest,
       ROUND(AVG(LengthOfServiceYears), 1) AS average_years,
       MEDIAN(LengthOfServiceYears) AS median_years,
       MAX(LengthOfServiceYears) AS longest
FROM `realcare`.`project`.`ace_clean`;


-- 3.3 Absent hours
SELECT MIN(AbsentHours) AS lowest,
       ROUND(AVG(AbsentHours), 1) AS average_hours,
       MEDIAN(AbsentHours) AS median_hours,
       MAX(AbsentHours) AS highest
FROM `realcare`.`project`.`ace_abs`;


-- 3.4 Headcount by department (1200 = total employees, used to get the %)
SELECT Department, COUNT(*) AS employees,
       ROUND(100.0 * COUNT(*) / 1200, 1) AS percent_of_total
FROM `realcare`.`project`.`ace_clean`
GROUP BY Department
ORDER BY employees DESC;


-- 3.5 Headcount by job title
SELECT JobTitle, Department, COUNT(*) AS employees
FROM `realcare`.`project`.`ace_clean`
GROUP BY JobTitle, Department
ORDER BY employees DESC;


-- 3.6 Headcount by store / city
SELECT StoreID, City, Province, BusinessUnit, Division,
    COUNT(*) AS employees
FROM `realcare`.`project`.`ace_clean`
GROUP BY StoreID, City, Province, BusinessUnit, Division
ORDER BY employees DESC;


-- 3.7 Headcount by business unit and by division
SELECT BusinessUnit,
       COUNT(*) AS employees
FROM `realcare`.`project`.`ace_clean`
GROUP BY BusinessUnit;

-- Division ----------
SELECT Division,
       COUNT(*) AS employees
FROM `realcare`.`project`.`ace_clean`
GROUP BY Division;


-- 3.8 Headcount by gender
SELECT Gender,
       COUNT(*) AS employees,
       ROUND(100.0 * COUNT(*) / 1200, 1) AS percent_of_total
FROM `realcare`.`project`.`ace_clean`
GROUP BY Gender
ORDER BY employees DESC;


-- 3.9 Full-time vs part-time
SELECT EmploymentType,
       COUNT(*) AS employees
FROM `realcare`.`project`.`ace_clean`
GROUP BY EmploymentType;


-- 4. Workforce composition and staffing balance

-- 4.1 Employees in each department, store by store
SELECT StoreID, City,
       COUNT(*) AS total,
       SUM(CASE WHEN Department = 'Sales' THEN 1 ELSE 0 END) AS sales,
       SUM(CASE WHEN Department = 'Customer Service' THEN 1 ELSE 0 END) AS customer_service,
       SUM(CASE WHEN Department = 'Inventory' THEN 1 ELSE 0 END) AS inventory,
       SUM(CASE WHEN Department = 'Operations' THEN 1 ELSE 0 END) AS operations,
       SUM(CASE WHEN Department = 'Management' THEN 1 ELSE 0 END) AS management,
       SUM(CASE WHEN Department = 'Human Resources' THEN 1 ELSE 0 END) AS hr
FROM `realcare`.`project`.`ace_clean`
GROUP BY StoreID, City
ORDER BY total DESC;


-- 4.2 Supervisors per store and how many staff each supervisor covers
SELECT StoreID, City,
       COUNT(*) AS total_staff,
       SUM(IsSupervisor) AS supervisors,
       ROUND(COUNT(*) * 1.0 / SUM(IsSupervisor), 1) AS staff_per_supervisor,
       SUM(CASE WHEN JobTitle = 'Store Manager' THEN 1 ELSE 0 END) AS store_managers
FROM `realcare`.`project`.`ace_clean`
GROUP BY StoreID, City
ORDER BY staff_per_supervisor;


-- 4.3 Supervisors vs other staff in each department
SELECT Department,
       SUM(IsSupervisor) AS supervisors,
       COUNT(*) - SUM(IsSupervisor) AS other_staff
FROM `realcare`.`project`.`ace_clean`
GROUP BY Department;


-- 4.4 Gender by department
SELECT Department, Gender,
       COUNT(*) AS employees
FROM `realcare`.`project`.`ace_clean`
GROUP BY Department, Gender
ORDER BY Department, employees DESC;


--  ## 5. Age and tenure

-- 5.1 Employees in each age group
SELECT AgeGroup,
       COUNT(*) AS employees
FROM `realcare`.`project`.`ace_clean`
GROUP BY AgeGroup
ORDER BY AgeGroup;


-- 5.2 Employees in each tenure group
SELECT TenureGroup,
    COUNT(*) AS employees
FROM `realcare`.`project`.`ace_clean`
GROUP BY TenureGroup
ORDER BY TenureGroup;


-- 5.3 Age and tenure by department, plus retirement risk (55+) and early-tenure risk (under 1 year)
SELECT Department,
       COUNT(*) AS employees,
       MEDIAN(AgeYears) AS median_age,
       MEDIAN(LengthOfServiceYears) AS median_tenure,
       SUM(CASE WHEN AgeYears >= 55 THEN 1 ELSE 0 END) AS aged_55_plus,
       SUM(CASE WHEN LengthOfServiceYears < 1 THEN 1 ELSE 0 END) AS under_1_year
FROM `realcare`.`project`.`ace_clean`
GROUP BY Department
ORDER BY employees DESC;


-- 5.4 Same view by store
SELECT StoreID, City,
       COUNT(*) AS employees,
       ROUND(AVG(AgeYears), 1) AS average_age,
       ROUND(AVG(LengthOfServiceYears), 1) AS average_tenure,
       SUM(CASE WHEN AgeYears >= 55 THEN 1 ELSE 0 END) AS aged_55_plus,
       SUM(CASE WHEN LengthOfServiceYears < 1 THEN 1 ELSE 0 END) AS under_1_year
FROM `realcare`.`project`.`ace_clean`
GROUP BY StoreID, City
ORDER BY employees DESC;


-- 5.5 Which job titles have the most people aged 55+?
SELECT JobTitle,
       COUNT(*) AS aged_55_plus
FROM `realcare`.`project`.`ace_clean`
WHERE AgeYears >= 55
GROUP BY JobTitle
ORDER BY aged_55_plus DESC;


-- 5.6 Employees still on the roster, by year hired
SELECT YEAR(HireDate) AS hire_year,
       COUNT(*) AS employees
FROM `realcare`.`project`.`ace_clean`
WHERE YEAR(HireDate) >= 2018
GROUP BY YEAR(HireDate)
ORDER BY hire_year;


--  6. Absenteeism
-- All absence queries use ace_abs (1,198 employees with absence data), so the 2 blanks do not distort results.


-- 6.1 Overall absence
SELECT COUNT(*) AS employees,
       SUM(AbsentHours) AS total_absent_hours,
       ROUND(100.0 * SUM(AbsentHours) / SUM(ScheduledHours2025), 2) AS absence_rate_percent,
       SUM(CASE WHEN AbsentHours = 0 THEN 1 ELSE 0 END) AS employees_with_zero_absence,
       SUM(CASE WHEN AbsentHours >= 80 THEN 1 ELSE 0 END) AS employees_80_hours_or_more
FROM `realcare`.`project`.`ace_abs`;


-- 6.2 Histogram data: how many employees fall in each 20-hour band (0 = 0-19 hours, 20 = 20-39 ...)
SELECT FLOOR(AbsentHours / 20) * 20 AS hours_band_start,
       COUNT(*) AS employees
FROM `realcare`.`project`.`ace_abs`
GROUP BY FLOOR(AbsentHours / 20) * 20
ORDER BY hours_band_start;


-- 6.3 How concentrated is absence? Employees with MORE than 104 hours are about the top 10% (104 is the 90th percentile).
SELECT COUNT(*) AS employees,
       SUM(AbsentHours) AS their_absent_hours,
       ROUND(100.0 * SUM(AbsentHours) / (SELECT SUM(AbsentHours)
       FROM `realcare`.`project`.`ace_abs`), 1) AS percent_of_all_absent_hours
FROM `realcare`.`project`.`ace_abs`
WHERE AbsentHours > 104;


-- 6.4 Absence by store
SELECT StoreID, City, COUNT(*) AS employees,
       SUM(AbsentHours) AS absent_hours,
       ROUND(100.0 * SUM(AbsentHours) / SUM(ScheduledHours2025), 2) AS absence_rate_percent,
       ROUND(AVG(AbsentHours), 1) AS average_hours,
       SUM(CASE WHEN AbsentHours >= 80 THEN 1 ELSE 0 END) AS employees_80_plus_hours
FROM `realcare`.`project`.`ace_abs`
GROUP BY StoreID, City
ORDER BY absence_rate_percent DESC;


-- 6.5 Absence by department
SELECT Department,
       COUNT(*) AS employees,
       SUM(AbsentHours) AS absent_hours,
       ROUND(100.0 * SUM(AbsentHours) / SUM(ScheduledHours2025), 2) AS absence_rate_percent,
       ROUND(AVG(AbsentHours), 1) AS average_hours,
       MEDIAN(AbsentHours) AS median_hours
FROM `realcare`.`project`.`ace_abs`
GROUP BY Department
ORDER BY absence_rate_percent DESC;


-- 6.6 Absence by job title
SELECT JobTitle,
       COUNT(*) AS employees,
       ROUND(100.0 * SUM(AbsentHours) / SUM(ScheduledHours2025), 2) AS absence_rate_percent,
       ROUND(AVG(AbsentHours), 1) AS average_hours
FROM `realcare`.`project`.`ace_abs`
GROUP BY JobTitle
ORDER BY absence_rate_percent DESC;


-- 6.7 Absence by gender
SELECT Gender,
       COUNT(*) AS employees,
       ROUND(100.0 * SUM(AbsentHours) / SUM(ScheduledHours2025), 2) AS absence_rate_percent
FROM `realcare`.`project`.`ace_abs`
GROUP BY Gender
ORDER BY absence_rate_percent DESC;


-- 6.8 Absence by age group
SELECT AgeGroup,
       COUNT(*) AS employees,
       ROUND(100.0 * SUM(AbsentHours) / SUM(ScheduledHours2025), 2) AS absence_rate_percent
FROM `realcare`.`project`.`ace_abs`
GROUP BY AgeGroup
ORDER BY AgeGroup;


-- 6.9 Absence by length of service
SELECT TenureGroup,
       COUNT(*) AS employees,
       ROUND(100.0 * SUM(AbsentHours) / SUM(ScheduledHours2025), 2) AS absence_rate_percent
FROM `realcare`.`project`.`ace_abs`
GROUP BY TenureGroup
ORDER BY TenureGroup;


-- 6.10 Absence by full-time / part-time
SELECT EmploymentType,
       COUNT(*) AS employees,
       ROUND(AVG(AbsentHours), 1) AS average_hours,
       ROUND(100.0 * SUM(AbsentHours) / SUM(ScheduledHours2025), 2) AS absence_rate_percent
FROM `realcare`.`project`.`ace_abs`
GROUP BY EmploymentType;


-- 6.11 Absence by province and by division
SELECT Province,
       COUNT(*) AS employees,
       ROUND(100.0 * SUM(AbsentHours) / SUM(ScheduledHours2025), 2) AS absence_rate_percent
FROM `realcare`.`project`.`ace_abs`
GROUP BY Province
ORDER BY absence_rate_percent DESC;

-- Division  ----------
SELECT Division,
       COUNT(*) AS employees,
       ROUND(100.0 * SUM(AbsentHours) / SUM(ScheduledHours2025), 2) AS absence_rate_percent
FROM `realcare`.`project`.`ace_abs`
GROUP BY Division
ORDER BY absence_rate_percent DESC;


-- 6.12 Hot spots: absence by store AND department (only groups with 8+ employees, so tiny groups don't mislead)
SELECT StoreID, City, Department,
       COUNT(*) AS employees,
       ROUND(100.0 * SUM(AbsentHours) / SUM(ScheduledHours2025), 2) AS absence_rate_percent
FROM `realcare`.`project`.`ace_abs`
GROUP BY StoreID,
         City,
         Department
HAVING COUNT(*) >= 8
ORDER BY absence_rate_percent DESC;


-- 6.13 Fairness check: store ranking without people hired in 2025 (their scheduled hours are not pro-rated)
SELECT StoreID, City,
       COUNT(*) AS employees,
       ROUND(100.0 * SUM(AbsentHours) / SUM(ScheduledHours2025), 2) AS absence_rate_percent
FROM `realcare`.`project`.`ace_abs`
WHERE YEAR(HireDate) < 2025
GROUP BY StoreID, City
ORDER BY absence_rate_percent DESC;


-- 7. Correlations
--  A value near 0 = no relationship. Near +1 = rises together. Near -1 = one rises as the other falls.

SELECT ROUND(CORR(AgeYears, AbsentHours), 3) AS age_vs_absent_hours,
       ROUND(CORR(LengthOfServiceYears, AbsentHours), 3) AS tenure_vs_absent_hours,
       ROUND(CORR(AgeYears, LengthOfServiceYears), 3) AS age_vs_tenure
FROM `realcare`.`project`.`ace_abs`;


--- 8. Risk summary by store

-- One row per store: absence, retirement and early-tenure exposure together
SELECT StoreID, City,
       COUNT(*) AS employees,
       ROUND(100.0 * SUM(AbsentHours) / SUM(ScheduledHours2025), 2) AS absence_rate_percent,
       SUM(CASE WHEN AbsentHours >= 80 THEN 1 ELSE 0 END) AS employees_80_plus_hours,
       SUM(CASE WHEN AgeYears >= 55 THEN 1 ELSE 0 END) AS aged_55_plus,
       SUM(CASE WHEN LengthOfServiceYears < 1 THEN 1 ELSE 0 END) AS under_1_year
FROM `realcare`.`project`.`ace_abs`
GROUP BY StoreID, City
ORDER BY absence_rate_percent DESC;


-- Possible coverage gaps: stores with 1 or fewer Customer Service staff, or no HR, or no Store Manager
-- (uses ace_clean because this is about headcount, not absence)
SELECT StoreID,
       City,
       SUM(CASE WHEN Department = 'Customer Service' THEN 1 ELSE 0 END) AS customer_service_staff,
       SUM(CASE WHEN Department = 'Human Resources' THEN 1 ELSE 0 END) AS hr_staff,
       SUM(CASE WHEN JobTitle = 'Store Manager' THEN 1 ELSE 0 END) AS store_managers
FROM `realcare`.`project`.`ace_clean`
GROUP BY StoreID, City
HAVING SUM(CASE WHEN Department = 'Customer Service' THEN 1 ELSE 0 END) <= 1
    OR SUM(CASE WHEN Department = 'Human Resources' THEN 1 ELSE 0 END) = 0
    OR SUM(CASE WHEN JobTitle = 'Store Manager' THEN 1 ELSE 0 END) = 0;


-- 9. Extra queries for Databricks visualizations

-- 9.1 Boxplot data: one row per employee (use a Box plot: X = Department, Y = AbsentHours)
SELECT Department, AbsentHours
FROM `realcare`.`project`.`ace_abs`;


-- 9.2 Map data: one row per city with approximate coordinates (use a Map (markers) visualization)
SELECT City,
       COUNT(*) AS employees,
       ROUND(100.0 * SUM(AbsentHours) / SUM(ScheduledHours2025), 2) AS absence_rate_percent,
       CASE City
         WHEN 'Vancouver' THEN 49.28  WHEN 'Surrey' THEN 49.19    WHEN 'Victoria' THEN 48.43
         WHEN 'Kelowna' THEN 49.89    WHEN 'Calgary' THEN 51.05   WHEN 'Edmonton' THEN 53.55
         WHEN 'Red Deer' THEN 52.27   WHEN 'Regina' THEN 50.45    WHEN 'Saskatoon' THEN 52.13
         WHEN 'Winnipeg' THEN 49.90   WHEN 'Brandon' THEN 49.85 END AS latitude,
       CASE City
         WHEN 'Vancouver' THEN -123.12 WHEN 'Surrey' THEN -122.85 WHEN 'Victoria' THEN -123.37
         WHEN 'Kelowna' THEN -119.50   WHEN 'Calgary' THEN -114.07 WHEN 'Edmonton' THEN -113.49
         WHEN 'Red Deer' THEN -113.81  WHEN 'Regina' THEN -104.62  WHEN 'Saskatoon' THEN -106.67
         WHEN 'Winnipeg' THEN -97.14   WHEN 'Brandon' THEN -99.95 END AS longitude
FROM `realcare`.`project`.`ace_abs`
GROUP BY City;
