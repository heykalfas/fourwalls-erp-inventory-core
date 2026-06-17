USE [4WallsInventory];
GO

/* =========================================================
   MOD 75.10B — QUOTE PRODUCT RESOLUTION ENGINE
   Purpose:
   Design List default substrate/product name
   -> QuoteProductAliasMap
   -> ItemId / InventoryItemId / Inventory SKU
========================================================= */

/* 1. Helper function: normalize product aliases */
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


/* 2. Resolver procedure */
CREATE OR ALTER PROCEDURE dbo.usp_QuoteResolveProductAlias
    @AliasName NVARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @AliasNormalized NVARCHAR(200);

    SET @AliasNormalized = dbo.ufn_NormalizeQuoteAlias(@AliasName);

    SELECT TOP 1
        m.AliasMapId,
        m.AliasName,
        m.InventoryItemId,
        m.ItemId,
        m.InventorySku,
        m.InventoryItemName,
        m.ProductCategory,
        m.ProductType
    FROM dbo.QuoteProductAliasMap m
    WHERE m.IsActive = 1
      AND
      (
            m.AliasNormalizedShort = @AliasNormalized
         OR dbo.ufn_NormalizeQuoteAlias(m.InventoryItemName) = @AliasNormalized
         OR dbo.ufn_NormalizeQuoteAlias(m.InventorySku) = @AliasNormalized
      )
    ORDER BY
        m.IsPreferred DESC,
        m.AliasMapId;
END;
GO


/* 3. Replace design-default procedure so selected design resolves inventory */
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
                CASE
                    WHEN NULLIF(dl.ColorStyle, '') IS NULL THEN ''
                    ELSE CONCAT(' - ', dl.ColorStyle)
                END
            ) AS DesignName,

            pt.ProductTypeOptionId,
            dl.ProductType AS ProductTypeName,

            s.SubstrateOptionId,
            dl.Substrate AS SubstrateName,

            am.InventoryItemId,
            am.ItemId,

            COALESCE(
                NULLIF(dl.PatternName + ' - ' + dl.ColorStyle, ' - '),
                dl.Sku
            ) AS ProductName,

            dl.Brand AS Brand,
            dl.ProductType AS ProductType,
            dl.Substrate AS Product,

            dl.SellUom,
            dl.InkType,
            dl.Coating,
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
        LEFT JOIN dbo.QuoteConfigSubstrateOption s
            ON s.SubstrateName = dl.Substrate
        OUTER APPLY
        (
            SELECT TOP 1
                m.InventoryItemId,
                m.ItemId,
                m.InventorySku,
                m.InventoryItemName
            FROM dbo.QuoteProductAliasMap m
            WHERE m.IsActive = 1
              AND
              (
                    m.AliasNormalizedShort = dbo.ufn_NormalizeQuoteAlias(dl.Substrate)
                 OR m.AliasNormalizedShort = dbo.ufn_NormalizeQuoteAlias(dl.ProductType)
                 OR dbo.ufn_NormalizeQuoteAlias(m.InventoryItemName) = dbo.ufn_NormalizeQuoteAlias(dl.Substrate)
              )
            ORDER BY
                m.IsPreferred DESC,
                m.AliasMapId
        ) am
        WHERE dl.DesignListId = @DesignOptionId
          AND dl.IsActive = 1;

        RETURN;
    END;

    SELECT TOP 1
        d.ProductDefaultId,
        d.CustomerId,
        d.BrandOptionId,
        b.BrandName,
        d.DesignOptionId,
        des.DesignCode,
        des.DesignName,
        d.ProductTypeOptionId,
        pt.ProductTypeName,
        d.SubstrateOptionId,
        s.SubstrateName,
        COALESCE(d.InventoryItemId, am.InventoryItemId) AS InventoryItemId,
        COALESCE(d.ItemId, am.ItemId) AS ItemId,
        d.ProductName,
        d.Brand,
        d.ProductType,
        d.Product,
        d.SellUom,
        d.InkType,
        d.Coating,
        d.PrintSurface,
        d.StrikeOffFlag,
        d.PartsFlag,
        d.DefaultWidthIn,
        d.DefaultHeightIn,
        d.IsDefault
    FROM dbo.QuoteConfigProductDefault d
    LEFT JOIN dbo.QuoteConfigBrandOption b
        ON b.BrandOptionId = d.BrandOptionId
    LEFT JOIN dbo.QuoteConfigDesignOption des
        ON des.DesignOptionId = d.DesignOptionId
    LEFT JOIN dbo.QuoteConfigProductTypeOption pt
        ON pt.ProductTypeOptionId = d.ProductTypeOptionId
    LEFT JOIN dbo.QuoteConfigSubstrateOption s
        ON s.SubstrateOptionId = d.SubstrateOptionId
    OUTER APPLY
    (
        SELECT TOP 1
            m.InventoryItemId,
            m.ItemId
        FROM dbo.QuoteProductAliasMap m
        WHERE m.IsActive = 1
          AND
          (
                m.AliasNormalizedShort = dbo.ufn_NormalizeQuoteAlias(d.Product)
             OR m.AliasNormalizedShort = dbo.ufn_NormalizeQuoteAlias(s.SubstrateName)
             OR dbo.ufn_NormalizeQuoteAlias(m.InventoryItemName) = dbo.ufn_NormalizeQuoteAlias(d.Product)
          )
        ORDER BY
            m.IsPreferred DESC,
            m.AliasMapId
    ) am
    WHERE d.IsActive = 1
      AND (@CustomerId IS NULL OR d.CustomerId IS NULL OR d.CustomerId = @CustomerId)
      AND (@BrandOptionId IS NULL OR d.BrandOptionId IS NULL OR d.BrandOptionId = @BrandOptionId)
      AND (@ProductTypeOptionId IS NULL OR d.ProductTypeOptionId IS NULL OR d.ProductTypeOptionId = @ProductTypeOptionId)
      AND (@Substrate IS NULL OR d.Product = @Substrate OR s.SubstrateName = @Substrate)
      AND (@SellUom IS NULL OR d.SellUom = @SellUom)
      AND (@InkType IS NULL OR d.InkType = @InkType)
      AND (@Coating IS NULL OR d.Coating = @Coating)
    ORDER BY d.IsDefault DESC, d.ProductDefaultId;
END;
GO


/* 4. Replace quote line upsert so it resolves inventory before saving */
CREATE OR ALTER PROCEDURE dbo.usp_UpsertQuoteLine
    @QuoteLineId BIGINT = NULL OUTPUT,
    @QuoteId BIGINT,
    @LineNo INT = NULL,

    @ItemId INT = NULL,
    @InventoryItemId BIGINT = NULL,

    @ProductName VARCHAR(200) = NULL,
    @Brand VARCHAR(150) = NULL,
    @DesignCode VARCHAR(100) = NULL,
    @DesignName VARCHAR(200) = NULL,
    @ProductType VARCHAR(150) = NULL,
    @Product VARCHAR(200) = NULL,
    @SellUom VARCHAR(50) = NULL,
    @InkType VARCHAR(150) = NULL,
    @Coating VARCHAR(150) = NULL,
    @PrintSurface VARCHAR(150) = NULL,

    @StrikeOffFlag BIT = NULL,
    @PartsFlag BIT = NULL,

    @WidthIn DECIMAL(18,4) = NULL,
    @HeightIn DECIMAL(18,4) = NULL,
    @Quantity DECIMAL(18,4) = NULL,

    @ArtFee DECIMAL(18,2) = NULL,
    @BillableDesignHours DECIMAL(18,2) = NULL,
    @PurchasedArtCost DECIMAL(18,2) = NULL,
    @SpecialDesignNotes VARCHAR(1000) = NULL,

    @LineSubtotal DECIMAL(18,2) = NULL,
    @LineTotal DECIMAL(18,2) = NULL,

    @BrandId INT = NULL,
    @ProductTypeId INT = NULL,
    @ProductId INT = NULL,
    @SellUomId INT = NULL,
    @InkTypeId INT = NULL,
    @CoatingId INT = NULL,
    @PrintSurfaceId INT = NULL,

    @User VARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @QuoteId IS NULL
    BEGIN
        RAISERROR('QuoteId is required.', 16, 1);
        RETURN;
    END;

    DECLARE
        @ResolvedInventoryItemId BIGINT,
        @ResolvedItemId INT,
        @ResolvedSku NVARCHAR(100),
        @ResolvedItemName NVARCHAR(300);

    SELECT TOP 1
        @ResolvedInventoryItemId = m.InventoryItemId,
        @ResolvedItemId = m.ItemId,
        @ResolvedSku = m.InventorySku,
        @ResolvedItemName = m.InventoryItemName
    FROM dbo.QuoteProductAliasMap m
    WHERE m.IsActive = 1
      AND
      (
            m.AliasNormalizedShort = dbo.ufn_NormalizeQuoteAlias(@Product)
         OR m.AliasNormalizedShort = dbo.ufn_NormalizeQuoteAlias(@ProductName)
         OR m.AliasNormalizedShort = dbo.ufn_NormalizeQuoteAlias(@DesignName)
         OR dbo.ufn_NormalizeQuoteAlias(m.InventoryItemName) = dbo.ufn_NormalizeQuoteAlias(@Product)
      )
    ORDER BY
        m.IsPreferred DESC,
        m.AliasMapId;

    SET @InventoryItemId = COALESCE(@InventoryItemId, @ResolvedInventoryItemId);
    SET @ItemId = COALESCE(@ItemId, @ResolvedItemId);

    IF @InventoryItemId IS NULL OR @ItemId IS NULL
    BEGIN
        RAISERROR('Quote line product could not be resolved to an inventory SKU. Admin alias mapping required.', 16, 1);
        RETURN;
    END;

    IF @QuoteLineId IS NULL OR @QuoteLineId = 0
    BEGIN
        IF @LineNo IS NULL
        BEGIN
            SELECT @LineNo = ISNULL(MAX([LineNo]), 0) + 1
            FROM dbo.QuoteLine
            WHERE QuoteId = @QuoteId;
        END;

        INSERT dbo.QuoteLine
        (
            QuoteId,
            [LineNo],
            ItemId,
            InventoryItemId,
            ProductName,
            Brand,
            DesignCode,
            DesignName,
            ProductType,
            Product,
            SellUom,
            InkType,
            Coating,
            PrintSurface,
            StrikeOffFlag,
            PartsFlag,
            WidthIn,
            HeightIn,
            Quantity,
            ArtFee,
            BillableDesignHours,
            PurchasedArtCost,
            SpecialDesignNotes,
            LineSubtotal,
            LineTotal,
            BrandId,
            ProductTypeId,
            ProductId,
            SellUomId,
            InkTypeId,
            CoatingId,
            PrintSurfaceId,
            CreatedAt,
            CreatedBy,
            UpdatedAt,
            UpdatedBy
        )
        VALUES
        (
            @QuoteId,
            @LineNo,
            @ItemId,
            @InventoryItemId,
            @ProductName,
            @Brand,
            @DesignCode,
            @DesignName,
            @ProductType,
            @Product,
            @SellUom,
            @InkType,
            @Coating,
            @PrintSurface,
            COALESCE(@StrikeOffFlag, 0),
            COALESCE(@PartsFlag, 0),
            @WidthIn,
            @HeightIn,
            @Quantity,
            @ArtFee,
            @BillableDesignHours,
            @PurchasedArtCost,
            @SpecialDesignNotes,
            @LineSubtotal,
            @LineTotal,
            @BrandId,
            @ProductTypeId,
            @ProductId,
            @SellUomId,
            @InkTypeId,
            @CoatingId,
            @PrintSurfaceId,
            SYSUTCDATETIME(),
            @User,
            SYSUTCDATETIME(),
            @User
        );

        SET @QuoteLineId = SCOPE_IDENTITY();
    END
    ELSE
    BEGIN
        UPDATE dbo.QuoteLine
        SET
            [LineNo] = COALESCE(@LineNo, [LineNo]),
            ItemId = @ItemId,
            InventoryItemId = @InventoryItemId,
            ProductName = @ProductName,
            Brand = @Brand,
            DesignCode = @DesignCode,
            DesignName = @DesignName,
            ProductType = @ProductType,
            Product = @Product,
            SellUom = @SellUom,
            InkType = @InkType,
            Coating = @Coating,
            PrintSurface = @PrintSurface,
            StrikeOffFlag = COALESCE(@StrikeOffFlag, StrikeOffFlag),
            PartsFlag = COALESCE(@PartsFlag, PartsFlag),
            WidthIn = @WidthIn,
            HeightIn = @HeightIn,
            Quantity = @Quantity,
            ArtFee = @ArtFee,
            BillableDesignHours = @BillableDesignHours,
            PurchasedArtCost = @PurchasedArtCost,
            SpecialDesignNotes = @SpecialDesignNotes,
            LineSubtotal = @LineSubtotal,
            LineTotal = @LineTotal,
            BrandId = @BrandId,
            ProductTypeId = @ProductTypeId,
            ProductId = @ProductId,
            SellUomId = @SellUomId,
            InkTypeId = @InkTypeId,
            CoatingId = @CoatingId,
            PrintSurfaceId = @PrintSurfaceId,
            UpdatedAt = SYSUTCDATETIME(),
            UpdatedBy = @User
        WHERE QuoteLineId = @QuoteLineId;

        IF @@ROWCOUNT = 0
        BEGIN
            RAISERROR('QuoteLineId not found for update.', 16, 1);
            RETURN;
        END;
    END;

    EXEC dbo.usp_RecalcQuoteTotalsFromPricing
        @QuoteId = @QuoteId,
        @TaxRate = NULL,
        @User = @User;

    SELECT *
    FROM dbo.vQuoteLines_Edit
    WHERE QuoteLineId = @QuoteLineId;
END;
GO


/* 5. Validation: confirm DS Plaster resolves */
EXEC dbo.usp_QuoteResolveProductAlias
    @AliasName = 'Plaster 20oz';
GO

EXEC dbo.usp_QuoteResolveProductAlias
    @AliasName = 'Dreamscape Plaster 20oz';
GO

EXEC dbo.usp_QuoteResolveProductAlias
    @AliasName = 'DS Plaster';
GO