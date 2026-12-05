-- Snowflake Data Warehouse: Sales vs Targets (IMT 577, UW Information School)
-- Source: IMT577_8_15_Final_Submission_Ben_Cheng (final submission document)

-- 0. SESSION CONTEXT + ACCESS-LAYER SCHEMA
USE ROLE BULLFROG_ROLE;
USE WAREHOUSE BULLFROG_WH;
USE DATABASE BULLFROG_DB;

CREATE SCHEMA IF NOT EXISTS IMT577_DW_BEN_CHENG_FINAL;
USE SCHEMA IMT577_DW_BEN_CHENG_FINAL;


-- A1. Dimension pass-through views (7): exact copies, explicit columns, no SELECT *
CREATE OR REPLACE SECURE VIEW vw_Dim_Location AS
SELECT DimLocationID, Address, City, PostalCode, State_Province, Country
FROM BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.Dim_Location;

CREATE OR REPLACE SECURE VIEW vw_Dim_Channel AS
SELECT DimChannelID, ChannelID, ChannelCategoryID, ChannelName, ChannelCategory
FROM BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.Dim_Channel;

CREATE OR REPLACE SECURE VIEW vw_Dim_Product AS
SELECT DimProductID, ProductID, ProductTypeID, ProductCategoryID, ProductName,
       ProductType, ProductCategory, ProductRetailPrice, ProductWholesalePrice,
       ProductCost, ProductRetailProfit, ProductWholesaleUnitProfit,
       ProductProfitMarginUnitPercent
FROM BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.Dim_Product;

CREATE OR REPLACE SECURE VIEW vw_Dim_Store AS
SELECT DimStoreID, DimLocationID, SourceStoreID, StoreName, StoreNumber, StoreManager
FROM BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.Dim_Store;

CREATE OR REPLACE SECURE VIEW vw_Dim_Reseller AS
SELECT DimResellerID, DimLocationID, ResellerID, ResellerName, ContactName,
       PhoneNumber, Email
FROM BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.Dim_Reseller;

CREATE OR REPLACE SECURE VIEW vw_Dim_Customer AS
SELECT DimCustomerID, DimLocationID, CustomerID, CustomerFullName,
       CustomerFirstName, CustomerLastName, CustomerGender
FROM BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.Dim_Customer;

CREATE OR REPLACE SECURE VIEW vw_Dim_Date AS
SELECT DATE_PKEY, DATE, FULL_DATE_DESC, DAY_NUM_IN_WEEK, DAY_NUM_IN_MONTH,
       DAY_NUM_IN_YEAR, DAY_NAME, DAY_ABBREV, WEEKDAY_IND, US_HOLIDAY_IND,
       BENCO_HOLIDAY_IND, MONTH_END_IND, WEEK_BEGIN_DATE_NKEY, WEEK_BEGIN_DATE,
       WEEK_END_DATE_NKEY, WEEK_END_DATE, WEEK_NUM_IN_YEAR, MONTH_NAME,
       MONTH_ABBREV, MONTH_NUM_IN_YEAR, YEARMONTH, QUARTER, YEARQUARTER, YEAR,
       FISCAL_WEEK_NUM, FISCAL_MONTH_NUM, FISCAL_YEARMONTH, FISCAL_QUARTER,
       FISCAL_YEARQUARTER, FISCAL_HALFYEAR, FISCAL_YEAR, SQL_TIMESTAMP,
       CURRENT_ROW_IND, EFFECTIVE_DATE, EXPIRATION_DATE
FROM BULLFROG_DB.IMT577_DW_BEN_CHENG_DIMENSION.DIM_DATE;

-- A2. Fact pass-through views (3): exact copies, explicit columns, no SELECT *
CREATE OR REPLACE SECURE VIEW vw_Fact_SalesActual AS
SELECT DimProductID, DimStoreID, DimResellerID, DimCustomerID, DimChannelID,
       DimSaleDateID, DimLocationID, SalesHeaderID, SalesDetailID, SaleAmount,
       SaleQuantity, SaleUnitPrice, SaleExtendedCost, SaleTotalProfit
FROM BULLFROG_DB.IMT577_DW_BEN_CHENG_FACTS.Fact_SalesActual;

CREATE OR REPLACE SECURE VIEW vw_Fact_SRCSalesTarget AS
SELECT DimStoreID, DimResellerID, DimChannelID, DimTargetDateID, SalesTargetAmount
FROM BULLFROG_DB.IMT577_DW_BEN_CHENG_FACTS.Fact_SRCSalesTarget;

CREATE OR REPLACE SECURE VIEW vw_Fact_ProductSalesTarget AS
SELECT DimProductID, DimTargetDateID, ProductTargetSalesQuantity
FROM BULLFROG_DB.IMT577_DW_BEN_CHENG_FACTS.Fact_ProductSalesTarget;


