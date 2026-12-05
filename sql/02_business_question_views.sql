-- Snowflake Data Warehouse: Sales vs Targets (IMT 577, UW Information School)
-- Source: IMT577_8_15_Final_Submission_Ben_Cheng (final submission document)
-- Requires the dimension and fact schemas plus 01_passthrough_views.sql.
-- One secure view per assigned business question; each drives a Tableau dashboard.

-- 0. SESSION CONTEXT + ACCESS-LAYER SCHEMA
USE ROLE BULLFROG_ROLE;
USE WAREHOUSE BULLFROG_WH;
USE DATABASE BULLFROG_DB;

CREATE SCHEMA IF NOT EXISTS IMT577_DW_BEN_CHENG_FINAL;
USE SCHEMA IMT577_DW_BEN_CHENG_FINAL;


-- ===============================================================
-- QUESTION 1: Overall assessment of Stores 5 and 8.
--   How are they performing vs target? Will they meet their 2014
--   target? Should either be closed? How to maximize profit?
--
-- HOW THIS VIEW ANSWERS IT:
--   Returns one row per store per year with actual sales, the
--   store's sales target for that year, attainment % (actual /
--   target), variance to target, total profit, and year-over-year
--   sales growth. Actuals come from Fact_SalesActual; targets from
--   the store rows of Fact_SRCSalesTarget. All stores are included
--   so Stores 5 and 8 can be judged against the rest of the chain.
--
-- HOW IT IS VISUALIZED IN TABLEAU:
--   Side-by-side bar chart of ActualSales vs TargetSales by store,
--   filtered to Year = 2014, with AttainmentPct as a label/color.
--   A second bar of YoY_GrowthPct shows momentum into 2014.
-- ===============================================================
CREATE OR REPLACE SECURE VIEW vw_Q1_StoreSalesVsTarget AS
WITH actuals AS (
    SELECT ds.DimStoreID, ds.StoreNumber, dd.YEAR AS SalesYear,
           SUM(fa.SaleAmount)      AS ActualSales,
           SUM(fa.SaleTotalProfit) AS ActualProfit
    FROM BULLFROG_DB.IMT577_DW_BEN_CHENG_FACTS.Fact_SalesActual fa
    JOIN BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.Dim_Store ds
        ON fa.DimStoreID = ds.DimStoreID
    JOIN BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.DIM_DATE dd
        ON fa.DimSaleDateID = dd.DATE_PKEY
    WHERE ds.DimStoreID <> -1
    GROUP BY ds.DimStoreID, ds.StoreNumber, dd.YEAR
),
targets AS (
    SELECT ds.DimStoreID, dd.YEAR AS TargetYear,
           SUM(ft.SalesTargetAmount) AS TargetSales
    FROM BULLFROG_DB.IMT577_DW_BEN_CHENG_FACTS.Fact_SRCSalesTarget ft
    JOIN BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.Dim_Store ds
        ON ft.DimStoreID = ds.DimStoreID
    JOIN BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.DIM_DATE dd
        ON ft.DimTargetDateID = dd.DATE_PKEY
    WHERE ds.DimStoreID <> -1
    GROUP BY ds.DimStoreID, dd.YEAR
)
SELECT a.StoreNumber, a.SalesYear, a.ActualSales, t.TargetSales, a.ActualProfit,
       ROUND(a.ActualSales / NULLIF(t.TargetSales,0) * 100, 1) AS AttainmentPct,
       a.ActualSales - t.TargetSales                          AS VarianceToTarget,
       ROUND((a.ActualSales
              - LAG(a.ActualSales) OVER (PARTITION BY a.DimStoreID ORDER BY a.SalesYear))
             / NULLIF(LAG(a.ActualSales) OVER (PARTITION BY a.DimStoreID ORDER BY a.SalesYear),0)
             * 100, 1)                                        AS YoY_GrowthPct
FROM actuals a
LEFT JOIN targets t
    ON a.DimStoreID = t.DimStoreID AND a.SalesYear = t.TargetYear;



-- ===============================================================
-- QUESTION 2: Recommend SEPARATE 2013 and 2014 bonus amounts per
--   store. 2013 pool = $500,000; 2014 pool = $400,000. Base it on
--   how well stores sell Product Types 'Men's Casual' and
--   'Women's Casual'.
--
-- HOW THIS VIEW ANSWERS IT:
--   For each store and year it sums sales of ONLY the two casual
--   product types, computes each store's share of total casual
--   sales that year (window SUM over the year), and multiplies that
--   share by the year's bonus pool ($500K in 2013, $400K in 2014)
--   to produce a recommended bonus. All stores are included so the
--   proportional split is correct; Tableau highlights 5 and 8.
--
-- HOW IT IS VISUALIZED IN TABLEAU:
--   Grouped bar chart: X = StoreNumber, color/stack = SalesYear,
--   Y = RecommendedBonus, with PctOfCasualSales as a tooltip. A
--   companion bar of CasualSales shows what drives each bonus.
-- ===============================================================
CREATE OR REPLACE SECURE VIEW vw_Q2_CasualBonusAllocation AS
WITH casual AS (
    SELECT ds.StoreNumber, dd.YEAR AS SalesYear,
           SUM(fa.SaleAmount) AS CasualSales
    FROM BULLFROG_DB.IMT577_DW_BEN_CHENG_FACTS.Fact_SalesActual fa
    JOIN BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.Dim_Store ds
        ON fa.DimStoreID = ds.DimStoreID
    JOIN BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.Dim_Product dp
        ON fa.DimProductID = dp.DimProductID
    JOIN BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.DIM_DATE dd
        ON fa.DimSaleDateID = dd.DATE_PKEY
    WHERE ds.DimStoreID <> -1
      AND dd.YEAR IN (2013, 2014)
      AND dp.ProductType IN ('Men''s Casual', 'Women''s Casual')
    GROUP BY ds.StoreNumber, dd.YEAR
)
SELECT StoreNumber, SalesYear, CasualSales,
       SUM(CasualSales) OVER (PARTITION BY SalesYear) AS TotalCasualSalesYear,
       ROUND(CasualSales
             / NULLIF(SUM(CasualSales) OVER (PARTITION BY SalesYear),0) * 100, 2) AS PctOfCasualSales,
       CASE SalesYear WHEN 2013 THEN 500000 WHEN 2014 THEN 400000 END AS BonusPool,
       ROUND(CasualSales
             / NULLIF(SUM(CasualSales) OVER (PARTITION BY SalesYear),0)
             * CASE SalesYear WHEN 2013 THEN 500000 WHEN 2014 THEN 400000 END, 2) AS RecommendedBonus
FROM casual;



-- ===============================================================
-- QUESTION 3: Assess product sales by DAY OF THE WEEK at Stores 5
--   and 8. What can we learn about sales trends?
--
-- HOW THIS VIEW ANSWERS IT:
--   Joins Fact_SalesActual to Dim_Date (DAY_NAME / DAY_NUM_IN_WEEK)
--   and Dim_Product (ProductCategory), filtered to Stores 5 and 8,
--   and aggregates sales, units, profit, and transaction count per
--   store / day-of-week / product category. DAY_NUM_IN_WEEK orders
--   the days Sun to Sat in Tableau rather than alphabetically.
--
-- HOW IT IS VISUALIZED IN TABLEAU:
--   Heat map (or grouped bars): X = DAY_NAME ordered by
--   DAY_NUM_IN_WEEK, rows = StoreNumber, color = SUM(TotalSales),
--   with ProductCategory as a filter/breakdown.
-- ===============================================================
CREATE OR REPLACE SECURE VIEW vw_Q3_DayOfWeekSales AS
SELECT ds.StoreNumber, dd.DAY_NUM_IN_WEEK, dd.DAY_NAME, dp.ProductCategory,
       SUM(fa.SaleAmount)               AS TotalSales,
       SUM(fa.SaleQuantity)             AS TotalUnits,
       SUM(fa.SaleTotalProfit)          AS TotalProfit,
       COUNT(DISTINCT fa.SalesHeaderID) AS TransactionCount
FROM BULLFROG_DB.IMT577_DW_BEN_CHENG_FACTS.Fact_SalesActual fa
JOIN BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.Dim_Store ds
    ON fa.DimStoreID = ds.DimStoreID
JOIN BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.DIM_DATE dd
    ON fa.DimSaleDateID = dd.DATE_PKEY
JOIN BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.Dim_Product dp
    ON fa.DimProductID = dp.DimProductID
WHERE ds.StoreNumber IN ('5', '8')
GROUP BY ds.StoreNumber, dd.DAY_NUM_IN_WEEK, dd.DAY_NAME, dp.ProductCategory;



-- ===============================================================
-- QUESTION 4: Compare stores in states with MORE THAN ONE store
--   against stores that are the ONLY store in their state. What can
--   we learn about having multiple stores in a state?
--
-- HOW THIS VIEW ANSWERS IT:
--   Derives each store's state from Dim_Location (via
--   Dim_Store.DimLocationID), counts stores per state, and tags each
--   store 'Multi-Store State' or 'Single-Store State'. It then
--   attaches total sales, profit, and units per store. Tableau
--   averages the two groups to compare per-store performance.
--
-- HOW IT IS VISUALIZED IN TABLEAU:
--   Bar chart: X = StateType (two bars), Y = AVG(TotalSales) and
--   AVG(TotalProfit) per store. A filled map colored by StateType,
--   sized by TotalSales, shows the geographic clustering pattern.
-- ===============================================================
CREATE OR REPLACE SECURE VIEW vw_Q4_MultiStoreStateComparison AS
WITH store_state AS (
    SELECT ds.DimStoreID, ds.StoreNumber, dl.State_Province AS State
    FROM BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.Dim_Store ds
    JOIN BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.Dim_Location dl
        ON ds.DimLocationID = dl.DimLocationID
    WHERE ds.DimStoreID <> -1
),
state_counts AS (
    SELECT State, COUNT(*) AS StoresInState
    FROM store_state GROUP BY State
),
store_sales AS (
    SELECT fa.DimStoreID,
           SUM(fa.SaleAmount)      AS TotalSales,
           SUM(fa.SaleTotalProfit) AS TotalProfit,
           SUM(fa.SaleQuantity)    AS TotalUnits
    FROM BULLFROG_DB.IMT577_DW_BEN_CHENG_FACTS.Fact_SalesActual fa
    WHERE fa.DimStoreID <> -1
    GROUP BY fa.DimStoreID
)
SELECT ss.StoreNumber, ss.State, sc.StoresInState,
       CASE WHEN sc.StoresInState > 1 THEN 'Multi-Store State'
            ELSE 'Single-Store State' END AS StateType,
       COALESCE(sl.TotalSales,0)  AS TotalSales,
       COALESCE(sl.TotalProfit,0) AS TotalProfit,
       COALESCE(sl.TotalUnits,0)  AS TotalUnits
FROM store_state ss
JOIN state_counts sc ON ss.State = sc.State
LEFT JOIN store_sales sl ON ss.DimStoreID = sl.DimStoreID;


