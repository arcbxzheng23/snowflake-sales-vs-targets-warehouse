-- Snowflake Data Warehouse: Sales vs Targets (IMT 577, UW Information School)
-- Excerpt from the assignment 7.11 fact-load submission (trimmed for length).
-- Published at https://arcbxzheng23.github.io/2026/06/01/imt577-snowflake-warehouse.html

-- Loading actual sales into the fact table.
-- Every dimension key is looked up from staging. A missing match becomes the
-- Unknown member (-1), and unit price divides by NULLIF so a zero quantity
-- cannot break the load.

INSERT INTO Fact_SalesActual (
    DimProductID, DimStoreID, DimResellerID, DimCustomerID, DimChannelID,
    DimSaleDateID, DimLocationID, SalesHeaderID, SalesDetailID,
    SaleAmount, SaleQuantity, SaleUnitPrice, SaleExtendedCost, SaleTotalProfit
)
SELECT
    COALESCE(p.DimProductID,   -1),
    COALESCE(s.DimStoreID,     -1),
    COALESCE(r.DimResellerID,  -1),
    COALESCE(cu.DimCustomerID, -1),
    COALESCE(ch.DimChannelID,  -1),
    COALESCE(d.DATE_PKEY,      -1)                                    AS DimSaleDateID,
    COALESCE(s.DimLocationID, cu.DimLocationID, r.DimLocationID, -1),
    sd.SalesHeaderID,
    sd.SalesDetailID,
    COALESCE(sd.SalesAmount, 0),
    COALESCE(sd.SalesQuantity, 0),
    COALESCE(sd.SalesAmount / NULLIF(sd.SalesQuantity, 0), 0),
    COALESCE(sd.SalesQuantity * p.ProductCost, 0),
    COALESCE(sd.SalesAmount - (sd.SalesQuantity * p.ProductCost), 0)
FROM STAGING.STAGING_SALESDETAIL sd
JOIN      STAGING.STAGING_SALESHEADER sh ON sh.SalesHeaderID = sd.SalesHeaderID
LEFT JOIN Dim_Product  p  ON p.ProductID     = sd.ProductID
LEFT JOIN Dim_Store    s  ON s.SourceStoreID = sh.StoreID
LEFT JOIN Dim_Reseller r  ON r.ResellerID    = sh.ResellerID
LEFT JOIN Dim_Customer cu ON cu.CustomerID   = sh.CustomerID
LEFT JOIN Dim_Channel  ch ON ch.ChannelID    = sh.ChannelID
LEFT JOIN Dim_Date     d  ON d.Date          = TO_DATE(sh.Date, 'MM/DD/YY');

-- Checking how many rows fell back to Unknown.
-- A fact row that lands on -1 means a lookup failed, so this query counts
-- them per dimension after every load.

SELECT
    SUM(CASE WHEN DimProductID  = -1 THEN 1 ELSE 0 END) AS unknown_product,
    SUM(CASE WHEN DimStoreID    = -1 THEN 1 ELSE 0 END) AS unknown_store,
    SUM(CASE WHEN DimResellerID = -1 THEN 1 ELSE 0 END) AS unknown_reseller,
    SUM(CASE WHEN DimCustomerID = -1 THEN 1 ELSE 0 END) AS unknown_customer,
    SUM(CASE WHEN DimChannelID  = -1 THEN 1 ELSE 0 END) AS unknown_channel,
    SUM(CASE WHEN DimSaleDateID = -1 THEN 1 ELSE 0 END) AS unknown_date,
    SUM(CASE WHEN DimLocationID = -1 THEN 1 ELSE 0 END) AS unknown_location,
    COUNT(*) AS total_rows
FROM Fact_SalesActual;
