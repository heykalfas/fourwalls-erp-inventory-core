USE [4WallsInventory];
GO

/* =========================================================
   MOD 77.9A
   BARCODE / TRAVELER SCAN FOUNDATION
========================================================= */


/* =========================================================
   1. SCAN EVENT LOG
========================================================= */

IF OBJECT_ID('dbo.ProductionScanEvent', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ProductionScanEvent
    (
        ScanEventId BIGINT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_ProductionScanEvent PRIMARY KEY,

        ScanCode NVARCHAR(200) NOT NULL,

        ScanType NVARCHAR(50) NULL,

        ProductionOrderId BIGINT NULL,
        ProductionOrderLineId BIGINT NULL,
        RoutingId BIGINT NULL,

        DepartmentCode NVARCHAR(50) NULL,

        ActionCode NVARCHAR(50) NULL,

        ResultStatus NVARCHAR(50) NOT NULL,
        ResultMessage NVARCHAR(1000) NULL,

        ScannedBy NVARCHAR(100) NULL,
        ScannedAt DATETIME2 NOT NULL
            CONSTRAINT DF_ProductionScanEvent_ScannedAt DEFAULT(SYSUTCDATETIME()),

        DeviceName NVARCHAR(100) NULL,
        StationName NVARCHAR(100) NULL
    );
END;
GO


/* =========================================================
   2. INDEXES
========================================================= */

IF NOT EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_ProductionScanEvent_ScanCode'
      AND object_id = OBJECT_ID('dbo.ProductionScanEvent')
)
BEGIN
    CREATE INDEX IX_ProductionScanEvent_ScanCode
    ON dbo.ProductionScanEvent
    (
        ScanCode,
        ScannedAt DESC
    );
END;
GO

IF NOT EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_ProductionScanEvent_Routing'
      AND object_id = OBJECT_ID('dbo.ProductionScanEvent')
)
BEGIN
    CREATE INDEX IX_ProductionScanEvent_Routing
    ON dbo.ProductionScanEvent
    (
        RoutingId,
        ScannedAt DESC
    );
END;
GO


/* =========================================================
   3. SCANNABLE ROUTING VIEW
   Barcode pattern:
   PO:<ProductionOrderId>
   POL:<ProductionOrderLineId>
   ROUTE:<RoutingId>
========================================================= */

CREATE OR ALTER VIEW dbo.vProductionRoutingScanCodes
AS
SELECT
    po.ProductionOrderId,
    po.ProductionOrderNumber,

    pol.ProductionOrderLineId,
    pol.[LineNo],

    r.RoutingId,
    r.RouteSequence,
    r.DepartmentCode,
    r.DepartmentName,
    r.Status,

    CAST(CONCAT('PO:', po.ProductionOrderId) AS NVARCHAR(200)) AS ProductionOrderScanCode,
    CAST(CONCAT('POL:', pol.ProductionOrderLineId) AS NVARCHAR(200)) AS ProductionLineScanCode,
    CAST(CONCAT('ROUTE:', r.RoutingId) AS NVARCHAR(200)) AS RoutingScanCode,

    pol.ProductName,
    pol.Brand,
    pol.ProductType,
    pol.Product,
    pol.WidthIn,
    pol.HeightIn,
    pol.Quantity,
    pol.QtyToProduce,

    r.AssignedTo,
    r.StartedAt,
    r.StartedBy,
    r.CompletedAt,
    r.CompletedBy,
    r.Notes
FROM dbo.ProductionOrder po
INNER JOIN dbo.ProductionOrderLine pol
    ON pol.ProductionOrderId = po.ProductionOrderId
INNER JOIN dbo.ProductionOrderLineRouting r
    ON r.ProductionOrderLineId = pol.ProductionOrderLineId
WHERE ISNULL(po.IsActive, 1) = 1
  AND ISNULL(pol.IsActive, 1) = 1
  AND r.IsActive = 1;
GO


/* =========================================================
   4. RESOLVE SCAN CODE
========================================================= */

CREATE OR ALTER PROCEDURE dbo.usp_ProductionScan_Resolve
    @ScanCode NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE
        @CleanScanCode NVARCHAR(200),
        @ScanType NVARCHAR(50),
        @EntityId BIGINT;

    SET @CleanScanCode = UPPER(LTRIM(RTRIM(@ScanCode)));

    IF @CleanScanCode LIKE 'ROUTE:%'
    BEGIN
        SET @ScanType = 'ROUTE';
        SET @EntityId = TRY_CONVERT(BIGINT, REPLACE(@CleanScanCode, 'ROUTE:', ''));

        SELECT TOP 1
            'ROUTE' AS ScanType,
            RoutingId,
            ProductionOrderId,
            ProductionOrderNumber,
            ProductionOrderLineId,
            [LineNo],
            DepartmentCode,
            DepartmentName,
            Status,
            ProductName,
            Brand,
            ProductType,
            Product,
            WidthIn,
            HeightIn,
            Quantity,
            QtyToProduce,
            RoutingScanCode AS ScanCode
        FROM dbo.vProductionRoutingScanCodes
        WHERE RoutingId = @EntityId;

        RETURN;
    END;

    IF @CleanScanCode LIKE 'POL:%'
    BEGIN
        SET @ScanType = 'PRODUCTION_LINE';
        SET @EntityId = TRY_CONVERT(BIGINT, REPLACE(@CleanScanCode, 'POL:', ''));

        SELECT TOP 100
            'PRODUCTION_LINE' AS ScanType,
            RoutingId,
            ProductionOrderId,
            ProductionOrderNumber,
            ProductionOrderLineId,
            [LineNo],
            DepartmentCode,
            DepartmentName,
            Status,
            ProductName,
            Brand,
            ProductType,
            Product,
            WidthIn,
            HeightIn,
            Quantity,
            QtyToProduce,
            ProductionLineScanCode AS ScanCode
        FROM dbo.vProductionRoutingScanCodes
        WHERE ProductionOrderLineId = @EntityId
        ORDER BY RouteSequence;

        RETURN;
    END;

    IF @CleanScanCode LIKE 'PO:%'
    BEGIN
        SET @ScanType = 'PRODUCTION_ORDER';
        SET @EntityId = TRY_CONVERT(BIGINT, REPLACE(@CleanScanCode, 'PO:', ''));

        SELECT TOP 100
            'PRODUCTION_ORDER' AS ScanType,
            RoutingId,
            ProductionOrderId,
            ProductionOrderNumber,
            ProductionOrderLineId,
            [LineNo],
            DepartmentCode,
            DepartmentName,
            Status,
            ProductName,
            Brand,
            ProductType,
            Product,
            WidthIn,
            HeightIn,
            Quantity,
            QtyToProduce,
            ProductionOrderScanCode AS ScanCode
        FROM dbo.vProductionRoutingScanCodes
        WHERE ProductionOrderId = @EntityId
        ORDER BY [LineNo], RouteSequence;

        RETURN;
    END;

    RAISERROR('Scan code not recognized. Expected PO:<id>, POL:<id>, or ROUTE:<id>.', 16, 1);
END;
GO


/* =========================================================
   5. PROCESS SCAN ACTION
   Actions:
   RESOLVE
   START
   COMPLETE
   RESET
   REOPEN
========================================================= */

CREATE OR ALTER PROCEDURE dbo.usp_ProductionScan_Process
    @ScanCode NVARCHAR(200),
    @ActionCode NVARCHAR(50) = 'RESOLVE',
    @User NVARCHAR(100) = NULL,
    @DeviceName NVARCHAR(100) = NULL,
    @StationName NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @User IS NULL
        SET @User = 'scanner';

    DECLARE
        @CleanScanCode NVARCHAR(200),
        @RoutingId BIGINT,
        @ProductionOrderId BIGINT,
        @ProductionOrderLineId BIGINT,
        @DepartmentCode NVARCHAR(50),
        @ResultStatus NVARCHAR(50),
        @ResultMessage NVARCHAR(1000);

    SET @CleanScanCode = UPPER(LTRIM(RTRIM(@ScanCode)));
    SET @ActionCode = UPPER(LTRIM(RTRIM(ISNULL(@ActionCode, 'RESOLVE'))));

    IF @CleanScanCode NOT LIKE 'ROUTE:%'
    BEGIN
        SET @ResultStatus = 'ERROR';
        SET @ResultMessage = 'Action scans require a ROUTE:<RoutingId> barcode.';

        INSERT dbo.ProductionScanEvent
        (
            ScanCode,
            ScanType,
            ActionCode,
            ResultStatus,
            ResultMessage,
            ScannedBy,
            DeviceName,
            StationName
        )
        VALUES
        (
            @CleanScanCode,
            'UNKNOWN',
            @ActionCode,
            @ResultStatus,
            @ResultMessage,
            @User,
            @DeviceName,
            @StationName
        );

        RAISERROR(@ResultMessage, 16, 1);
        RETURN;
    END;

    SET @RoutingId = TRY_CONVERT(BIGINT, REPLACE(@CleanScanCode, 'ROUTE:', ''));

    SELECT
        @ProductionOrderId = ProductionOrderId,
        @ProductionOrderLineId = ProductionOrderLineId,
        @DepartmentCode = DepartmentCode
    FROM dbo.ProductionOrderLineRouting
    WHERE RoutingId = @RoutingId
      AND IsActive = 1;

    IF @RoutingId IS NULL
       OR @ProductionOrderLineId IS NULL
    BEGIN
        SET @ResultStatus = 'ERROR';
        SET @ResultMessage = 'Routing barcode not found.';

        INSERT dbo.ProductionScanEvent
        (
            ScanCode,
            ScanType,
            RoutingId,
            ActionCode,
            ResultStatus,
            ResultMessage,
            ScannedBy,
            DeviceName,
            StationName
        )
        VALUES
        (
            @CleanScanCode,
            'ROUTE',
            @RoutingId,
            @ActionCode,
            @ResultStatus,
            @ResultMessage,
            @User,
            @DeviceName,
            @StationName
        );

        RAISERROR(@ResultMessage, 16, 1);
        RETURN;
    END;

    BEGIN TRY

        IF @ActionCode = 'RESOLVE'
        BEGIN
            SET @ResultStatus = 'OK';
            SET @ResultMessage = 'Routing barcode resolved.';
        END
        ELSE IF @ActionCode = 'START'
        BEGIN
            EXEC dbo.usp_ProductionRouting_StartStep
                @RoutingId = @RoutingId,
                @User = @User;

            SET @ResultStatus = 'OK';
            SET @ResultMessage = 'Routing step started.';
        END
        ELSE IF @ActionCode = 'COMPLETE'
        BEGIN
            EXEC dbo.usp_ProductionRouting_CompleteStep
                @RoutingId = @RoutingId,
                @User = @User,
                @Notes = NULL;

            SET @ResultStatus = 'OK';
            SET @ResultMessage = 'Routing step completed.';
        END
        ELSE IF @ActionCode = 'RESET'
        BEGIN
            EXEC dbo.usp_ProductionRouting_ResetStep
                @RoutingId = @RoutingId,
                @User = @User;

            SET @ResultStatus = 'OK';
            SET @ResultMessage = 'Routing step reset.';
        END
        ELSE IF @ActionCode = 'REOPEN'
        BEGIN
            EXEC dbo.usp_ProductionRouting_ReopenStep
                @RoutingId = @RoutingId,
                @User = @User;

            SET @ResultStatus = 'OK';
            SET @ResultMessage = 'Routing step reopened.';
        END
        ELSE
        BEGIN
            SET @ResultStatus = 'ERROR';
            SET @ResultMessage = 'Unsupported scan action.';
            RAISERROR(@ResultMessage, 16, 1);
        END;

    END TRY
    BEGIN CATCH

        SET @ResultStatus = 'ERROR';
        SET @ResultMessage = ERROR_MESSAGE();

        INSERT dbo.ProductionScanEvent
        (
            ScanCode,
            ScanType,
            ProductionOrderId,
            ProductionOrderLineId,
            RoutingId,
            DepartmentCode,
            ActionCode,
            ResultStatus,
            ResultMessage,
            ScannedBy,
            DeviceName,
            StationName
        )
        VALUES
        (
            @CleanScanCode,
            'ROUTE',
            @ProductionOrderId,
            @ProductionOrderLineId,
            @RoutingId,
            @DepartmentCode,
            @ActionCode,
            @ResultStatus,
            @ResultMessage,
            @User,
            @DeviceName,
            @StationName
        );

        RAISERROR(@ResultMessage, 16, 1);
        RETURN;

    END CATCH;

    INSERT dbo.ProductionScanEvent
    (
        ScanCode,
        ScanType,
        ProductionOrderId,
        ProductionOrderLineId,
        RoutingId,
        DepartmentCode,
        ActionCode,
        ResultStatus,
        ResultMessage,
        ScannedBy,
        DeviceName,
        StationName
    )
    VALUES
    (
        @CleanScanCode,
        'ROUTE',
        @ProductionOrderId,
        @ProductionOrderLineId,
        @RoutingId,
        @DepartmentCode,
        @ActionCode,
        @ResultStatus,
        @ResultMessage,
        @User,
        @DeviceName,
        @StationName
    );

    SELECT
        @ResultStatus AS ResultStatus,
        @ResultMessage AS ResultMessage,
        @RoutingId AS RoutingId,
        @ProductionOrderId AS ProductionOrderId,
        @ProductionOrderLineId AS ProductionOrderLineId,
        @DepartmentCode AS DepartmentCode;
END;
GO


/* =========================================================
   6. VALIDATION
========================================================= */

SELECT TOP 100
    ProductionOrderId,
    ProductionOrderNumber,
    ProductionOrderLineId,
    [LineNo],
    RoutingId,
    DepartmentCode,
    DepartmentName,
    Status,
    ProductionOrderScanCode,
    ProductionLineScanCode,
    RoutingScanCode
FROM dbo.vProductionRoutingScanCodes
ORDER BY
    ProductionOrderId DESC,
    [LineNo],
    RouteSequence;
GO