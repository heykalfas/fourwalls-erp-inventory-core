USE [4WallsInventory];
GO

/* =========================================================
   MOD 75.11A - PRODUCT TRANSLATION MAP
   Source: translation_list.xlsx
   Purpose:
   - Editable source of truth for quote-facing substrate/product wording
   - Maps Design List values + Product List values to ERP inventory SKU
   - Product/Substrate dropdown uses Category = 'Substrate'
   - ProductName/Sell Name comes from SellName when populated
   - User edits to dbo.QuoteProductTranslationMap immediately affect dropdown/default logic
========================================================= */

CREATE OR ALTER FUNCTION dbo.ufn_NormalizeQuoteAlias
(
    @Value NVARCHAR(400)
)
RETURNS NVARCHAR(200)
AS
BEGIN
    RETURN LEFT(
        UPPER(
            REPLACE(
            REPLACE(
            REPLACE(
            REPLACE(
            REPLACE(LTRIM(RTRIM(ISNULL(@Value, ''))),
                ' ', ''),
                '-', ''),
                '"', ''),
                '.', ''),
                '&', 'AND')
        ),
        200
    );
END;
GO

IF OBJECT_ID('dbo.QuoteProductTranslationMap', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.QuoteProductTranslationMap
    (
        TranslationId INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_QuoteProductTranslationMap PRIMARY KEY,

        DesignListValue NVARCHAR(300) NULL,
        ProductListValue NVARCHAR(300) NULL,
        InventoryProductName NVARCHAR(300) NULL,
        InventorySku NVARCHAR(100) NULL,
        SellName NVARCHAR(300) NULL,
        ProductType NVARCHAR(150) NULL,
        SellUom NVARCHAR(100) NULL,
        InkType NVARCHAR(150) NULL,
        Coating NVARCHAR(150) NULL,
        Category NVARCHAR(100) NULL,

        IsActive BIT NOT NULL CONSTRAINT DF_QuoteProductTranslationMap_IsActive DEFAULT(1),
        CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_QuoteProductTranslationMap_CreatedAt DEFAULT(SYSUTCDATETIME()),
        CreatedBy VARCHAR(100) NULL,
        UpdatedAt DATETIME2 NULL,
        UpdatedBy VARCHAR(100) NULL,

        DesignListNormalizedShort NVARCHAR(200) NULL,
        ProductListNormalizedShort NVARCHAR(200) NULL,
        InventoryNameNormalizedShort NVARCHAR(200) NULL,
        InventorySkuNormalizedShort NVARCHAR(200) NULL,
        SellNameNormalizedShort NVARCHAR(200) NULL
    );
END;
GO

IF COL_LENGTH('dbo.QuoteProductTranslationMap', 'DesignListNormalizedShort') IS NULL
BEGIN
    ALTER TABLE dbo.QuoteProductTranslationMap ADD DesignListNormalizedShort NVARCHAR(200) NULL;
END;
GO
IF COL_LENGTH('dbo.QuoteProductTranslationMap', 'ProductListNormalizedShort') IS NULL
BEGIN
    ALTER TABLE dbo.QuoteProductTranslationMap ADD ProductListNormalizedShort NVARCHAR(200) NULL;
END;
GO
IF COL_LENGTH('dbo.QuoteProductTranslationMap', 'InventoryNameNormalizedShort') IS NULL
BEGIN
    ALTER TABLE dbo.QuoteProductTranslationMap ADD InventoryNameNormalizedShort NVARCHAR(200) NULL;
END;
GO
IF COL_LENGTH('dbo.QuoteProductTranslationMap', 'InventorySkuNormalizedShort') IS NULL
BEGIN
    ALTER TABLE dbo.QuoteProductTranslationMap ADD InventorySkuNormalizedShort NVARCHAR(200) NULL;
END;
GO
IF COL_LENGTH('dbo.QuoteProductTranslationMap', 'SellNameNormalizedShort') IS NULL
BEGIN
    ALTER TABLE dbo.QuoteProductTranslationMap ADD SellNameNormalizedShort NVARCHAR(200) NULL;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_QuoteProductTranslationMap_Normalize
ON dbo.QuoteProductTranslationMap
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE t
    SET
        DesignListNormalizedShort = dbo.ufn_NormalizeQuoteAlias(t.DesignListValue),
        ProductListNormalizedShort = dbo.ufn_NormalizeQuoteAlias(t.ProductListValue),
        InventoryNameNormalizedShort = dbo.ufn_NormalizeQuoteAlias(t.InventoryProductName),
        InventorySkuNormalizedShort = dbo.ufn_NormalizeQuoteAlias(t.InventorySku),
        SellNameNormalizedShort = dbo.ufn_NormalizeQuoteAlias(t.SellName)
    FROM dbo.QuoteProductTranslationMap t
    INNER JOIN inserted i
        ON i.TranslationId = t.TranslationId;
END;
GO

UPDATE dbo.QuoteProductTranslationMap
SET
    DesignListNormalizedShort = dbo.ufn_NormalizeQuoteAlias(DesignListValue),
    ProductListNormalizedShort = dbo.ufn_NormalizeQuoteAlias(ProductListValue),
    InventoryNameNormalizedShort = dbo.ufn_NormalizeQuoteAlias(InventoryProductName),
    InventorySkuNormalizedShort = dbo.ufn_NormalizeQuoteAlias(InventorySku),
    SellNameNormalizedShort = dbo.ufn_NormalizeQuoteAlias(SellName);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.QuoteProductTranslationMap') AND name = 'IX_QPTM_DesignList')
    CREATE INDEX IX_QPTM_DesignList ON dbo.QuoteProductTranslationMap(DesignListNormalizedShort);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.QuoteProductTranslationMap') AND name = 'IX_QPTM_ProductList')
    CREATE INDEX IX_QPTM_ProductList ON dbo.QuoteProductTranslationMap(ProductListNormalizedShort);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.QuoteProductTranslationMap') AND name = 'IX_QPTM_InventorySku')
    CREATE INDEX IX_QPTM_InventorySku ON dbo.QuoteProductTranslationMap(InventorySkuNormalizedShort);
GO

/* Imported rows from translation_list.xlsx.
   Rerunning this package will not overwrite existing manual nonblank edits with blanks. */
DECLARE @TranslationSeed TABLE
(
    DesignListValue NVARCHAR(300) NULL,
    ProductListValue NVARCHAR(300) NULL,
    InventoryProductName NVARCHAR(300) NULL,
    InventorySku NVARCHAR(100) NULL,
    SellName NVARCHAR(300) NULL,
    ProductType NVARCHAR(150) NULL,
    SellUom NVARCHAR(100) NULL,
    InkType NVARCHAR(150) NULL,
    Coating NVARCHAR(150) NULL,
    Category NVARCHAR(100) NULL
);

INSERT INTO @TranslationSeed
(
    DesignListValue,
    ProductListValue,
    InventoryProductName,
    InventorySku,
    SellName,
    ProductType,
    SellUom,
    InkType,
    Coating,
    Category
)
VALUES
        (N'Abaco Beach', NULL, N'Abaco Beach', N'16438', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Briteline IM2201BK', NULL, N'Briteline IM2201BK', NULL, NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Canon WCVCA - PNS Linen', NULL, N'Canon WCVCA - PNS Linen', N'WCVCAUR54', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape 35oz Linen', NULL, N'Dreamscape 35oz Linen', N'DS-LINEN-35-54-50', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape Canvas 20oz - 54"', NULL, N'Dreamscape Canvas 20oz - 54"', N'DS-CANVAS-20-54-100', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape Canvas 20oz - 60"', NULL, N'Dreamscape Canvas 20oz - 60"', N'DS-CANVAS-20-60-100', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape Crisscross 20oz', NULL, N'Dreamscape Crisscross 20oz', N'DS-Crisscross-20-54-50', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape Matte 20oz - 54"', NULL, N'Dreamscape Matte 20oz - 54"', N'DS-MATTE-20-54-100', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape Matte 20oz - 60"', NULL, N'Dreamscape Matte 20oz - 60"', N'DS-MATTE-20-60-100', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape Mystical 20oz', NULL, N'Dreamscape Mystical 20oz', N'DS-MYSTICAL-20-54-100', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape Novalon Tapestry 20oz', NULL, N'Dreamscape Novalon Tapestry 20oz', N'DS-NOVALON TAPESTRY-20-54-50', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape Novalon Whisper 20oz', NULL, N'Dreamscape Novalon Whisper 20oz', N'DS-NOVALON WHISPER-20-54-100', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape Percale 20oz - (LBI/DR ONLY)', NULL, N'Dreamscape Percale 20oz - (LBI/DR ONLY)', N'4walls does not own', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape Plaster 20oz', NULL, N'Dreamscape Plaster 20oz', N'DS-PLASTER-20-54-100', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape Sequoia 20oz', NULL, N'Dreamscape Sequoia 20oz', N'DS-CUST SEQUOIA-20-54-100', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape Silk 20oz', NULL, N'Dreamscape Silk 20oz', N'DS-SILK-20-54-100', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape Silver Flash 20oz', NULL, N'Dreamscape Silver Flash 20oz', N'DS-SILVER FLASH-20-54-100', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape Suede 20oz - 54"', NULL, N'Dreamscape Suede 20oz - 54"', N'DS-SUEDE-20-54-100', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape Suede 20oz - 60"', NULL, N'Dreamscape Suede 20oz - 60"', N'DS-SUEDE-20-60-100', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Dreamscape Terralon 13oz', NULL, N'Dreamscape Terralon 13oz', N'DS-TERRALON sd -13-54-100', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'DS Plaster', N'Plaster 20oz', N'Dreamscape Plaster 20oz', N'DS-PLASTER-20-54-100', N'White Vinyl Stucco', N'Wallcovering', N'Custom (SqFt)', N'Color Only', N'Coated', N'Substrate'),
        (N'EconoVue 70/30', NULL, N'EconoVue 70/30', N'CFEVSL54x100-70/30', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'EconoVue 80/20', NULL, N'EconoVue 80/20', N'CFEVSL54x100-80/20', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Fisher Canvas 11oz', NULL, N'Fisher Canvas 11oz', N'GF 4308 ART CANVAS', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'HP DURABLE SMOOTH', NULL, N'HP DURABLE SMOOTH', N'V1Q57A', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'LINTEC E-2104ZC', NULL, N'LINTEC E-2104ZC', N'E-21 04ZC/61/150', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'MacTac Poodle - PNS Permanent', NULL, N'MacTac Poodle - PNS Permanent', N'MAC-PN628P', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'MacTac Roodle - PNS Repositionable', NULL, N'MacTac Roodle - PNS Repositionable', N'15346', NULL, N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Mylar ECO Basketweave', N'Mylar ECO Basketweave', N'Mylar ECO Basketweave', N'DG2027', N'Mylar ECO Basketweave', N'Wallcovering', N'Custom (SqFt)', N'White / Color', N'Coated', N'Substrate'),
        (N'Mylar ECO Braque', N'Mylar ECO Braque', N'Mylar ECO Braque', N'DG2074', N'Mylar ECO Braque', N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Mylar ECO Crossguard', N'Mylar ECO Crossguard', N'Mylar ECO Crossguard', N'DG2033', N'Mylar ECO Crossguard', N'Wallcovering', N'Custom (SqFt)', N'White / Color', N'Coated', N'Substrate'),
        (N'Mylar ECO Escher', N'Mylar ECO Escher', N'Mylar ECO Escher', N'DG2039', N'Mylar ECO Escher', N'Wallcovering', N'Custom (SqFt)', N'White / Color', N'Coated', N'Substrate'),
        (N'Mylar ECO Fiber', N'Mylar ECO Fiber', N'Mylar ECO Fiber', N'DG2016', N'Mylar ECO Fiber', N'Wallcovering', N'Custom (SqFt)', N'White / Color', N'Coated', N'Substrate'),
        (N'Mylar ECO Foiled Again', N'Mylar ECO Foiled Again', N'Mylar ECO Foiled Again', N'DG2035', N'Mylar ECO Foiled Again', N'Wallcovering', N'Custom (SqFt)', N'White / Color', N'Coated', N'Substrate'),
        (N'Mylar Eco Gold Tech Fabric', N'Mylar Eco Gold Tech Fabric', N'Mylar Eco Gold Tech Fabric', N'DG2017', N'Mylar Eco Gold Tech Fabric', N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Mylar ECO Jigsaw', N'Mylar ECO Jigsaw', N'Mylar ECO Jigsaw', N'DG2032', N'Mylar ECO Jigsaw', N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'Mylar ECO Silkworm', N'Mylar ECO Silkworm', N'Mylar ECO Silkworm', N'DG2029', N'Mylar ECO Silkworm', N'Wallcovering', N'Custom (SqFt)', N'White / Color', N'Coated', N'Substrate'),
        (N'Mylar ECO Snakeskin', N'Mylar ECO Snakeskin', N'Mylar ECO Snakeskin', N'DG2076', N'Mylar ECO Snakeskin', N'Wallcovering', N'Custom (SqFt)', N'White / Color', N'Coated', N'Substrate'),
        (N'Mylar ECO Stackstone', N'Mylar ECO Stackstone', N'Mylar ECO Stackstone', N'DG2075', N'Mylar ECO Stackstone', N'Wallcovering', N'Custom (SqFt)', N'White / Color', N'Coated', N'Substrate'),
        (N'Mylar ECO Stonehenge', N'Mylar ECO Stonehenge', N'Mylar ECO Stonehenge', N'DG2040', N'Mylar ECO Stonehenge', N'Wallcovering', N'Custom (SqFt)', N'Color Only', N'Coated', N'Substrate'),
        (N'Mylar ECO Stratum', N'Mylar ECO Stratum', N'Mylar ECO Stratum', N'DG2047', N'Mylar ECO Stratum', N'Wallcovering', N'Custom (SqFt)', N'White / Color', N'Coated', N'Substrate'),
        (N'Mylar ECO Tech Fabric', N'Mylar ECO Tech Fabric', N'Mylar ECO Tech Fabric', NULL, N'Mylar ECO Tech Fabric', N'Wallcovering', N'Custom (SqFt)', N'White / Color', N'Coated', N'Substrate'),
        (N'Mylar ECO Vertical Crepe', N'Mylar ECO Vertical Crepe', N'Mylar ECO Vertical Crepe', N'DG2037', N'Mylar ECO Vertical Crepe', N'Wallcovering', N'Custom (SqFt)', N'White / Color', N'Coated', N'Substrate'),
        (N'Mylar Vinyl Linen', N'Mylar Vinyl Linen', NULL, NULL, NULL, N'Wallcovering', N'Custom (SqFt)', N'White / Color', N'Coated', N'Substrate'),
        (N'Mylar Vinyl Smooth', N'Mylar Vinyl Smooth', NULL, NULL, NULL, N'Wallcovering', N'Custom (SqFt)', N'Color / Clear', N'Not Coated', N'Substrate'),
        (N'Polyester Window Film', N'Polyester Window Film', NULL, NULL, NULL, N'Window Film', N'Custom (SqFt)', N'White Only', N'Not Coated', N'Substrate'),
        (N'Silkwood, Qtr Cut Recon', N'Silkwood, Qtr Cut Recon', NULL, NULL, NULL, N'Architectural Materials', N'Sheet (3'' x 8'')', N'Color Only', N'Coated', N'Substrate'),
        (N'Silver Textured', N'Mylar Vinyl Linen', NULL, NULL, NULL, N'Wallcovering', N'Custom (SqFt)', N'White / Color', N'Coated', N'Substrate'),
        (N'Walnut, Qtr Cut', N'Walnut, Qtr Cut', NULL, NULL, NULL, N'Architectural Materials', N'Sheet (3'' x 10'')', N'Color Only', N'Coated', N'Substrate'),
        (N'White ECO Basketweave', N'White ECO Basketweave', N'White ECO Basketweave', N'DG2065', N'White ECO Basketweave', N'Wallcovering', N'Custom (SqFt)', N'Color Only', N'Coated', N'Substrate'),
        (N'White ECO Braque', N'White ECO Braque', N'White ECO Braque', N'DG2069', N'White ECO Braque', N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'White ECO Crossguard', N'White ECO Crossguard', N'White ECO Crossguard', N'DG2048', N'White ECO Crossguard', N'Wallcovering', N'Custom (SqFt)', N'Color Only', N'Coated', N'Substrate'),
        (N'White ECO Escher', N'White ECO Escher', N'White ECO Escher', N'DG2071', N'White ECO Escher', N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'White ECO Fiber', N'White ECO Fiber', N'White ECO Fiber', N'0', N'White ECO Fiber', N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'White ECO Foiled Again', N'White ECO Foiled Again', N'White ECO Foiled Again', N'DG2052', N'White ECO Foiled Again', N'Wallcovering', N'Custom (SqFt)', N'Color Only', N'Coated', N'Substrate'),
        (N'White ECO Jigsaw', N'White ECO Jigsaw', N'White ECO Jigsaw', N'DG2066', N'White ECO Jigsaw', N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'White ECO Silkworm', N'White ECO Silkworm', N'White ECO Silkworm', N'DG2054', N'White ECO Silkworm', N'Wallcovering', N'Custom (SqFt)', N'Color Only', N'Coated', N'Substrate'),
        (N'White ECO Snakeskin', N'White ECO Snakeskin', N'White ECO Snakeskin', N'DG2070', N'White ECO Snakeskin', N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'White ECO Stackstone', N'White ECO Stackstone', N'White ECO Stackstone', N'DG2053', N'White ECO Stackstone', N'Wallcovering', N'Custom (SqFt)', N'Color Only', N'Coated', N'Substrate'),
        (N'White ECO Stipple', N'White ECO Stipple', N'White ECO Stipple', N'0', N'White ECO Stipple', N'Wallcovering', N'Custom (SqFt)', NULL, NULL, N'Substrate'),
        (N'White ECO Stonehenge', N'White ECO Stonehenge', N'White ECO Stonehenge', N'DG2051', N'White ECO Stonehenge', N'Wallcovering', N'Custom (SqFt)', N'Color Only', N'Coated', N'Substrate'),
        (N'White ECO Stratum', N'White ECO Stratum', N'White ECO Stratum', N'DG2050', N'White ECO Stratum', N'Wallcovering', N'Custom (SqFt)', N'Color Only', N'Coated', N'Substrate'),
        (N'White ECO Tech Fabric', N'White ECO Tech Fabric', N'White ECO Tech Fabric', N'DG2072', N'White ECO Tech Fabric', N'Wallcovering', N'Custom (SqFt)', N'Color Only', N'Coated', N'Substrate'),
        (N'White ECO Vertical Crepe', N'White ECO Vertical Crepe', N'White ECO Vertical Crepe', NULL, N'White ECO Vertical Crepe', N'Wallcovering', N'Custom (SqFt)', N'Color Only', N'Coated', N'Substrate'),
        (N'White Embossed Vinyl', N'White Embossed Vinyl', N'White Embossed Vinyl', NULL, N'Embossed Vinyl', N'Wallcovering', N'Standard (Yard)', N'Color Only', N'Coated', N'Substrate'),
        (N'White Oak,  Qtr Cut', N'White Oak,  Qtr Cut', NULL, NULL, NULL, N'Architectural Materials', N'Sheet (3'' x 10'')', N'Color Only', N'Coated', N'Substrate'),
        (N'White Vinyl Semi-Smooth', N'White Vinyl Semi-Smooth', NULL, NULL, NULL, N'Wallcovering', N'Custom (SqFt)', N'3 Layer Textured Print', N'Not Coated', N'Substrate'),
        (N'White Vinyl Smooth', N'White Vinyl Smooth', NULL, NULL, NULL, N'Wallcovering', N'Custom (SqFt)', N'Color / Clear', N'Not Coated', N'Substrate'),
        (N'White Vinyl Stipple', N'White Vinyl Stipple', NULL, NULL, NULL, N'Wallcovering', N'Custom (SqFt)', N'Color Only', N'Coated', N'Substrate'),
        (N'Shipping Tubes - 6"', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, N'Packaging'),
        (N'Shipping Tubes - 8"', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, N'Packaging'),
        (N'Easy Clean UV Cleaner', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, N'Ink'),
        (N'InstaCure Guardian Matte UV Curable Coating', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, N'Ink'),
        (N'Q3R Ink - Black', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, N'Ink'),
        (N'Q3R Ink - Clear', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, N'Ink'),
        (N'Q3R Ink - Cyan', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, N'Ink'),
        (N'Q3R Ink - Magenta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, N'Ink'),
        (N'Q3R Ink - White', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, N'Ink'),
        (N'Q3R Ink - Yellow', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, N'Ink');

MERGE dbo.QuoteProductTranslationMap AS tgt
USING
(
    SELECT DISTINCT
        NULLIF(LTRIM(RTRIM(DesignListValue)), '') AS DesignListValue,
        NULLIF(LTRIM(RTRIM(ProductListValue)), '') AS ProductListValue,
        NULLIF(LTRIM(RTRIM(InventoryProductName)), '') AS InventoryProductName,
        NULLIF(LTRIM(RTRIM(InventorySku)), '') AS InventorySku,
        NULLIF(LTRIM(RTRIM(SellName)), '') AS SellName,
        NULLIF(LTRIM(RTRIM(ProductType)), '') AS ProductType,
        NULLIF(LTRIM(RTRIM(SellUom)), '') AS SellUom,
        NULLIF(LTRIM(RTRIM(InkType)), '') AS InkType,
        NULLIF(LTRIM(RTRIM(Coating)), '') AS Coating,
        NULLIF(LTRIM(RTRIM(Category)), '') AS Category
    FROM @TranslationSeed
    WHERE NULLIF(LTRIM(RTRIM(DesignListValue)), '') IS NOT NULL
) AS src
ON tgt.DesignListNormalizedShort = dbo.ufn_NormalizeQuoteAlias(src.DesignListValue)
WHEN MATCHED THEN
    UPDATE SET
        ProductListValue = COALESCE(src.ProductListValue, tgt.ProductListValue),
        InventoryProductName = COALESCE(src.InventoryProductName, tgt.InventoryProductName),
        InventorySku = COALESCE(src.InventorySku, tgt.InventorySku),
        SellName = COALESCE(src.SellName, tgt.SellName),
        ProductType = COALESCE(src.ProductType, tgt.ProductType),
        SellUom = COALESCE(src.SellUom, tgt.SellUom),
        InkType = COALESCE(src.InkType, tgt.InkType),
        Coating = COALESCE(src.Coating, tgt.Coating),
        Category = COALESCE(src.Category, tgt.Category),
        IsActive = 1,
        UpdatedAt = SYSUTCDATETIME(),
        UpdatedBy = 'mod-75-11a'
WHEN NOT MATCHED BY TARGET THEN
    INSERT
    (
        DesignListValue,
        ProductListValue,
        InventoryProductName,
        InventorySku,
        SellName,
        ProductType,
        SellUom,
        InkType,
        Coating,
        Category,
        IsActive,
        CreatedBy
    )
    VALUES
    (
        src.DesignListValue,
        src.ProductListValue,
        src.InventoryProductName,
        src.InventorySku,
        src.SellName,
        src.ProductType,
        src.SellUom,
        src.InkType,
        src.Coating,
        src.Category,
        1,
        'mod-75-11a'
    );
GO

CREATE OR ALTER VIEW dbo.vQuoteProductTranslationMap AS
SELECT
    t.TranslationId,
    t.DesignListValue,
    t.ProductListValue,
    t.InventoryProductName,
    t.InventorySku,
    t.SellName,
    t.ProductType,
    t.SellUom,
    t.InkType,
    t.Coating,
    t.Category,
    t.IsActive,
    t.CreatedAt,
    t.CreatedBy,
    t.UpdatedAt,
    t.UpdatedBy,
    ii.InventoryItemId,
    i.ItemId,
    CASE
        WHEN t.Category = 'Substrate' AND NULLIF(t.InventorySku, '') IS NULL THEN 'MISSING SKU'
        WHEN t.Category = 'Substrate' AND i.ItemId IS NULL THEN 'SKU NOT IN ITEM MASTER'
        WHEN t.Category = 'Substrate' AND ii.InventoryItemId IS NULL THEN 'SKU NOT IN INVENTORY ITEM'
        ELSE 'OK'
    END AS MappingStatus
FROM dbo.QuoteProductTranslationMap t
LEFT JOIN dbo.Item i
    ON dbo.ufn_NormalizeQuoteAlias(i.Sku) = t.InventorySkuNormalizedShort
LEFT JOIN dbo.InventoryItem ii
    ON dbo.ufn_NormalizeQuoteAlias(ii.ItemCode) = t.InventorySkuNormalizedShort
WHERE t.IsActive = 1;
GO

CREATE OR ALTER PROCEDURE dbo.usp_UpsertQuoteProductTranslationMap
    @TranslationId INT = NULL OUTPUT,
    @DesignListValue NVARCHAR(300),
    @ProductListValue NVARCHAR(300) = NULL,
    @InventoryProductName NVARCHAR(300) = NULL,
    @InventorySku NVARCHAR(100) = NULL,
    @SellName NVARCHAR(300) = NULL,
    @ProductType NVARCHAR(150) = NULL,
    @SellUom NVARCHAR(100) = NULL,
    @InkType NVARCHAR(150) = NULL,
    @Coating NVARCHAR(150) = NULL,
    @Category NVARCHAR(100) = NULL,
    @IsActive BIT = 1,
    @User VARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF NULLIF(LTRIM(RTRIM(@DesignListValue)), '') IS NULL
    BEGIN
        RAISERROR('DesignListValue is required.', 16, 1);
        RETURN;
    END;

    IF @TranslationId IS NULL OR @TranslationId = 0
    BEGIN
        SELECT TOP 1 @TranslationId = TranslationId
        FROM dbo.QuoteProductTranslationMap
        WHERE DesignListNormalizedShort = dbo.ufn_NormalizeQuoteAlias(@DesignListValue)
        ORDER BY TranslationId;
    END;

    IF @TranslationId IS NULL OR @TranslationId = 0
    BEGIN
        INSERT dbo.QuoteProductTranslationMap
        (
            DesignListValue, ProductListValue, InventoryProductName, InventorySku, SellName,
            ProductType, SellUom, InkType, Coating, Category, IsActive, CreatedBy
        )
        VALUES
        (
            @DesignListValue, @ProductListValue, @InventoryProductName, @InventorySku, @SellName,
            @ProductType, @SellUom, @InkType, @Coating, @Category, @IsActive, @User
        );

        SET @TranslationId = SCOPE_IDENTITY();
    END
    ELSE
    BEGIN
        UPDATE dbo.QuoteProductTranslationMap
        SET
            DesignListValue = @DesignListValue,
            ProductListValue = @ProductListValue,
            InventoryProductName = @InventoryProductName,
            InventorySku = @InventorySku,
            SellName = @SellName,
            ProductType = @ProductType,
            SellUom = @SellUom,
            InkType = @InkType,
            Coating = @Coating,
            Category = @Category,
            IsActive = @IsActive,
            UpdatedAt = SYSUTCDATETIME(),
            UpdatedBy = @User
        WHERE TranslationId = @TranslationId;
    END;

    SELECT *
    FROM dbo.vQuoteProductTranslationMap
    WHERE TranslationId = @TranslationId;
END;
GO

/* Sync alias map from the editable translation table. */
INSERT INTO dbo.QuoteProductAliasMap
(
    AliasName,
    InventoryItemId,
    ItemId,
    InventorySku,
    InventoryItemName,
    ProductCategory,
    ProductType,
    IsPreferred,
    IsActive,
    CreatedAt
)
SELECT
    aliases.AliasName,
    ii.InventoryItemId,
    i.ItemId,
    i.Sku,
    COALESCE(ii.ItemName, t.InventoryProductName),
    t.Category,
    t.ProductType,
    CASE WHEN aliases.AliasRank = 1 THEN 1 ELSE 0 END AS IsPreferred,
    1,
    SYSUTCDATETIME()
FROM dbo.QuoteProductTranslationMap t
CROSS APPLY
(
    VALUES
        (1, t.DesignListValue),
        (2, t.ProductListValue),
        (3, t.InventoryProductName),
        (4, t.SellName),
        (5, t.InventorySku)
) aliases(AliasRank, AliasName)
INNER JOIN dbo.Item i
    ON dbo.ufn_NormalizeQuoteAlias(i.Sku) = t.InventorySkuNormalizedShort
INNER JOIN dbo.InventoryItem ii
    ON dbo.ufn_NormalizeQuoteAlias(ii.ItemCode) = t.InventorySkuNormalizedShort
WHERE t.IsActive = 1
  AND NULLIF(LTRIM(RTRIM(aliases.AliasName)), '') IS NOT NULL
  AND NOT EXISTS
  (
        SELECT 1
        FROM dbo.QuoteProductAliasMap q
        WHERE q.AliasNormalizedShort = dbo.ufn_NormalizeQuoteAlias(aliases.AliasName)
          AND dbo.ufn_NormalizeQuoteAlias(ISNULL(q.InventorySku, '')) = t.InventorySkuNormalizedShort
  );
GO

CREATE OR ALTER PROCEDURE dbo.usp_QuoteConfig_GetSubstratesForProductType
    @ProductTypeOptionId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @ProductTypeName NVARCHAR(200);

    SELECT @ProductTypeName = ProductTypeName
    FROM dbo.QuoteConfigProductTypeOption
    WHERE ProductTypeOptionId = @ProductTypeOptionId;

    SELECT DISTINCT
        CAST(ISNULL(t.TranslationId, 0) AS INT) AS SubstrateOptionId,
        t.DesignListValue AS SubstrateName,
        ii.InventoryItemId,
        COALESCE(i.Sku, t.InventorySku) AS ItemCode
    FROM dbo.QuoteProductTranslationMap t
    LEFT JOIN dbo.Item i
        ON dbo.ufn_NormalizeQuoteAlias(i.Sku) = t.InventorySkuNormalizedShort
    LEFT JOIN dbo.InventoryItem ii
        ON dbo.ufn_NormalizeQuoteAlias(ii.ItemCode) = t.InventorySkuNormalizedShort
    WHERE t.IsActive = 1
      AND t.Category = 'Substrate'
      AND NULLIF(LTRIM(RTRIM(t.DesignListValue)), '') IS NOT NULL
      AND
      (
            @ProductTypeName IS NULL
         OR t.ProductType = @ProductTypeName
      )
    ORDER BY t.DesignListValue;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_QuoteConfig_GetSellUomsForSubstrate
    @Substrate NVARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT DISTINCT
        CAST(0 AS INT) AS SellUomOptionId,
        t.SellUom AS SellUomName,
        dbo.ufn_QuotePricingBasis(t.SellUom) AS PricingBasis
    FROM dbo.QuoteProductTranslationMap t
    WHERE t.IsActive = 1
      AND t.Category = 'Substrate'
      AND t.DesignListNormalizedShort = dbo.ufn_NormalizeQuoteAlias(@Substrate)
      AND NULLIF(LTRIM(RTRIM(t.SellUom)), '') IS NOT NULL

    UNION

    SELECT DISTINCT
        CAST(ISNULL(u.SellUomOptionId, 0) AS INT) AS SellUomOptionId,
        u.SellUomName,
        u.PricingBasis
    FROM dbo.QuoteConfigSellUomOption u
    WHERE u.IsActive = 1
      AND u.SellUomName IN ('Custom (SqFt)', 'Standard (Yard)')
    ORDER BY SellUomName;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_QuoteConfig_GetInkTypes
    @Substrate NVARCHAR(300),
    @SellUom NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT DISTINCT
        CAST(0 AS INT) AS InkTypeOptionId,
        t.InkType AS InkTypeName
    FROM dbo.QuoteProductTranslationMap t
    WHERE t.IsActive = 1
      AND t.Category = 'Substrate'
      AND t.DesignListNormalizedShort = dbo.ufn_NormalizeQuoteAlias(@Substrate)
      AND (t.SellUom = @SellUom OR @SellUom IS NULL)
      AND NULLIF(LTRIM(RTRIM(t.InkType)), '') IS NOT NULL
    ORDER BY InkTypeName;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_QuoteConfig_GetCoatings
    @Substrate NVARCHAR(300),
    @SellUom NVARCHAR(100),
    @InkType NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT DISTINCT
        CAST(0 AS INT) AS CoatingOptionId,
        t.Coating AS CoatingName
    FROM dbo.QuoteProductTranslationMap t
    WHERE t.IsActive = 1
      AND t.Category = 'Substrate'
      AND t.DesignListNormalizedShort = dbo.ufn_NormalizeQuoteAlias(@Substrate)
      AND (t.SellUom = @SellUom OR @SellUom IS NULL)
      AND (t.InkType = @InkType OR @InkType IS NULL)
      AND NULLIF(LTRIM(RTRIM(t.Coating)), '') IS NOT NULL
    ORDER BY CoatingName;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_QuoteConfig_GetDefaults
    @CustomerId INT = NULL,
    @BrandOptionId INT = NULL,
    @DesignOptionId INT = NULL,
    @ProductTypeOptionId INT = NULL,
    @Substrate NVARCHAR(300) = NULL,
    @SellUom NVARCHAR(100) = NULL,
    @InkType NVARCHAR(200) = NULL,
    @Coating NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @DesignOptionId IS NOT NULL
    BEGIN
        SELECT TOP 1
            CAST(dl.DesignListId AS BIGINT) AS ProductDefaultId,
            @CustomerId AS CustomerId,
            b.BrandOptionId,
            dl.Brand AS BrandName,
            CAST(dl.DesignListId AS INT) AS DesignOptionId,
            dl.Sku AS DesignCode,
            CONCAT(
                ISNULL(dl.PatternName, ''),
                CASE WHEN NULLIF(dl.ColorStyle, '') IS NULL THEN '' ELSE CONCAT(' - ', dl.ColorStyle) END
            ) AS DesignName,
            pt.ProductTypeOptionId,
            COALESCE(t.ProductType, dl.ProductType) AS ProductTypeName,
            CAST(t.TranslationId AS INT) AS SubstrateOptionId,
            COALESCE(t.DesignListValue, dl.Substrate) AS SubstrateName,
            ii.InventoryItemId,
            i.ItemId,
            COALESCE(NULLIF(t.SellName, ''), NULLIF(t.ProductListValue, ''), NULLIF(t.DesignListValue, ''), NULLIF(dl.PatternName + ' - ' + dl.ColorStyle, ' - '), dl.Sku) AS ProductName,
            dl.Brand AS Brand,
            COALESCE(t.ProductType, dl.ProductType) AS ProductType,
            COALESCE(t.DesignListValue, dl.Substrate) AS Product,
            COALESCE(t.SellUom, dl.SellUom) AS SellUom,
            COALESCE(t.InkType, dl.InkType) AS InkType,
            COALESCE(t.Coating, dl.Coating) AS Coating,
            dl.PrintSurface,
            CAST(0 AS BIT) AS StrikeOffFlag,
            CAST(0 AS BIT) AS PartsFlag,
            CAST(NULL AS DECIMAL(18,4)) AS DefaultWidthIn,
            CAST(NULL AS DECIMAL(18,4)) AS DefaultHeightIn,
            CAST(1 AS BIT) AS IsDefault
        FROM dbo.QuoteToolDesignList dl
        LEFT JOIN dbo.QuoteConfigBrandOption b
            ON b.BrandName = dl.Brand
        LEFT JOIN dbo.QuoteConfigProductTypeOption pt
            ON pt.ProductTypeName = dl.ProductType
        OUTER APPLY
        (
            SELECT TOP 1 *
            FROM dbo.QuoteProductTranslationMap qpt
            WHERE qpt.IsActive = 1
              AND qpt.Category = 'Substrate'
              AND
              (
                    qpt.DesignListNormalizedShort = dbo.ufn_NormalizeQuoteAlias(dl.Substrate)
                 OR qpt.ProductListNormalizedShort = dbo.ufn_NormalizeQuoteAlias(dl.Substrate)
                 OR qpt.InventoryNameNormalizedShort = dbo.ufn_NormalizeQuoteAlias(dl.Substrate)
              )
            ORDER BY
                CASE WHEN qpt.DesignListNormalizedShort = dbo.ufn_NormalizeQuoteAlias(dl.Substrate) THEN 0 ELSE 1 END,
                qpt.TranslationId
        ) t
        LEFT JOIN dbo.Item i
            ON dbo.ufn_NormalizeQuoteAlias(i.Sku) = t.InventorySkuNormalizedShort
        LEFT JOIN dbo.InventoryItem ii
            ON dbo.ufn_NormalizeQuoteAlias(ii.ItemCode) = t.InventorySkuNormalizedShort
        WHERE dl.DesignListId = @DesignOptionId
          AND dl.IsActive = 1;

        RETURN;
    END;

    SELECT TOP 1
        CAST(t.TranslationId AS BIGINT) AS ProductDefaultId,
        @CustomerId AS CustomerId,
        @BrandOptionId AS BrandOptionId,
        NULL AS BrandName,
        NULL AS DesignOptionId,
        NULL AS DesignCode,
        NULL AS DesignName,
        pt.ProductTypeOptionId,
        t.ProductType AS ProductTypeName,
        CAST(t.TranslationId AS INT) AS SubstrateOptionId,
        t.DesignListValue AS SubstrateName,
        ii.InventoryItemId,
        i.ItemId,
        COALESCE(NULLIF(t.SellName, ''), NULLIF(t.ProductListValue, ''), t.DesignListValue) AS ProductName,
        NULL AS Brand,
        t.ProductType,
        t.DesignListValue AS Product,
        t.SellUom,
        t.InkType,
        t.Coating,
        NULL AS PrintSurface,
        CAST(0 AS BIT) AS StrikeOffFlag,
        CAST(0 AS BIT) AS PartsFlag,
        CAST(NULL AS DECIMAL(18,4)) AS DefaultWidthIn,
        CAST(NULL AS DECIMAL(18,4)) AS DefaultHeightIn,
        CAST(1 AS BIT) AS IsDefault
    FROM dbo.QuoteProductTranslationMap t
    LEFT JOIN dbo.QuoteConfigProductTypeOption pt
        ON pt.ProductTypeName = t.ProductType
    LEFT JOIN dbo.Item i
        ON dbo.ufn_NormalizeQuoteAlias(i.Sku) = t.InventorySkuNormalizedShort
    LEFT JOIN dbo.InventoryItem ii
        ON dbo.ufn_NormalizeQuoteAlias(ii.ItemCode) = t.InventorySkuNormalizedShort
    WHERE t.IsActive = 1
      AND t.Category = 'Substrate'
      AND (@ProductTypeOptionId IS NULL OR pt.ProductTypeOptionId = @ProductTypeOptionId)
      AND (@Substrate IS NULL OR t.DesignListNormalizedShort = dbo.ufn_NormalizeQuoteAlias(@Substrate))
      AND (@SellUom IS NULL OR t.SellUom = @SellUom)
      AND (@InkType IS NULL OR t.InkType = @InkType)
      AND (@Coating IS NULL OR t.Coating = @Coating)
    ORDER BY t.TranslationId;
END;
GO

/* Validation */
SELECT TOP 100 *
FROM dbo.vQuoteProductTranslationMap
ORDER BY Category, DesignListValue;
GO

DECLARE @ValidationDesignOptionId INT;

SELECT TOP 1 @ValidationDesignOptionId = CAST(DesignListId AS INT)
FROM dbo.QuoteToolDesignList
WHERE Sku = 'L19-0103'
ORDER BY DesignListId;

EXEC dbo.usp_QuoteConfig_GetDefaults
    @DesignOptionId = @ValidationDesignOptionId;
GO

EXEC dbo.usp_QuoteConfig_GetSellUomsForSubstrate @Substrate = 'DS Plaster';
GO
EXEC dbo.usp_QuoteConfig_GetInkTypes @Substrate = 'DS Plaster', @SellUom = 'Custom (SqFt)';
GO
EXEC dbo.usp_QuoteConfig_GetCoatings @Substrate = 'DS Plaster', @SellUom = 'Custom (SqFt)', @InkType = 'Color Only';
GO
