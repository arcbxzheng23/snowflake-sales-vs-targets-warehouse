-- Snowflake Data Warehouse: Sales vs Targets (IMT 577, UW Information School)
-- Source: IMT577_8_15_Final_Submission_Ben_Cheng (final submission document)

-- PART D. VERIFICATION
-- Confirm all 14 views exist in the access layer
SHOW VIEWS IN SCHEMA BULLFROG_DB.IMT577_DW_BEN_CHENG_FINAL;

-- Spot-check each custom view returns rows
SELECT * FROM vw_Q1_StoreSalesVsTarget        ORDER BY StoreNumber, SalesYear;
SELECT * FROM vw_Q2_CasualBonusAllocation     ORDER BY SalesYear, StoreNumber;
SELECT * FROM vw_Q3_DayOfWeekSales            ORDER BY StoreNumber, DAY_NUM_IN_WEEK;
SELECT * FROM vw_Q4_MultiStoreStateComparison ORDER BY StateType, StoreNumber;
-- Result: SHOW VIEWS returns 14 secure views (is_secure = true), and all four custom views return rows.
