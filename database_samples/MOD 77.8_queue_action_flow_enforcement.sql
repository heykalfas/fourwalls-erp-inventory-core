USE [4WallsInventory];
GO

/* =========================================================
   MOD 77.8
   QUEUE ACTION FLOW ENFORCEMENT
   Prevents routing steps from being worked out of sequence.
========================================================= */


/* =========================================================
   1. VALIDATE ROUTING STEP CAN START
========================================================= */

CREATE OR ALTER PROCEDURE dbo.usp_ProductionRouting_ValidateCanStart
    @RoutingId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE
        @ProductionOrderLineId BIGINT,
        @RouteSequence INT,
        @BlockingCount INT;

    SELECT
        @ProductionOrderLineId = ProductionOrderLineId,
        @RouteSequence = RouteSequence
    FROM dbo.ProductionOrderLineRouting
    WHERE RoutingId = @RoutingId
      AND IsActive = 1;

    IF @ProductionOrderLineId IS NULL
    BEGIN
        RAISERROR('Routing step not found.', 16, 1);
        RETURN;
    END;

    SELECT
        @BlockingCount = COUNT(*)
    FROM dbo.ProductionOrderLineRouting
    WHERE ProductionOrderLineId = @ProductionOrderLineId
      AND IsActive = 1
      AND RouteSequence < @RouteSequence
      AND Status <> 'COMPLETE';

    IF ISNULL(@BlockingCount, 0) > 0
    BEGIN
        RAISERROR('Previous routing step must be completed before this step can start.', 16, 1);
        RETURN;
    END;
END;
GO


/* =========================================================
   2. VALIDATE ROUTING STEP CAN COMPLETE
========================================================= */

CREATE OR ALTER PROCEDURE dbo.usp_ProductionRouting_ValidateCanComplete
    @RoutingId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE
        @ProductionOrderLineId BIGINT,
        @RouteSequence INT,
        @CurrentStatus NVARCHAR(50),
        @BlockingCount INT;

    SELECT
        @ProductionOrderLineId = ProductionOrderLineId,
        @RouteSequence = RouteSequence,
        @CurrentStatus = Status
    FROM dbo.ProductionOrderLineRouting
    WHERE RoutingId = @RoutingId
      AND IsActive = 1;

    IF @ProductionOrderLineId IS NULL
    BEGIN
        RAISERROR('Routing step not found.', 16, 1);
        RETURN;
    END;

    SELECT
        @BlockingCount = COUNT(*)
    FROM dbo.ProductionOrderLineRouting
    WHERE ProductionOrderLineId = @ProductionOrderLineId
      AND IsActive = 1
      AND RouteSequence < @RouteSequence
      AND Status <> 'COMPLETE';

    IF ISNULL(@BlockingCount, 0) > 0
    BEGIN
        RAISERROR('Previous routing step must be completed before this step can be completed.', 16, 1);
        RETURN;
    END;

    IF ISNULL(@CurrentStatus, '') NOT IN ('IN_PROGRESS', 'COMPLETE')
    BEGIN
        RAISERROR('Routing step must be started before it can be completed.', 16, 1);
        RETURN;
    END;
END;
GO


/* =========================================================
   3. FULL REPLACEMENT
   START ROUTING STEP WITH SEQUENCE ENFORCEMENT
========================================================= */

CREATE OR ALTER PROCEDURE dbo.usp_ProductionRouting_StartStep
    @RoutingId BIGINT,
    @User NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @User IS NULL
        SET @User = 'system';

    DECLARE
        @ProductionOrderId BIGINT,
        @ProductionOrderLineId BIGINT;

    EXEC dbo.usp_ProductionRouting_ValidateCanStart
        @RoutingId = @RoutingId;

    SELECT
        @ProductionOrderId = ProductionOrderId,
        @ProductionOrderLineId = ProductionOrderLineId
    FROM dbo.ProductionOrderLineRouting
    WHERE RoutingId = @RoutingId
      AND IsActive = 1;

    UPDATE dbo.ProductionOrderLineRouting
    SET
        Status = 'IN_PROGRESS',
        StartedAt = COALESCE(StartedAt, SYSUTCDATETIME()),
        StartedBy = COALESCE(StartedBy, @User),
        UpdatedAt = SYSUTCDATETIME(),
        UpdatedBy = @User
    WHERE RoutingId = @RoutingId
      AND IsActive = 1;

    EXEC dbo.usp_ProductionRouting_SyncLineStatus
        @ProductionOrderLineId = @ProductionOrderLineId,
        @User = @User;

    EXEC dbo.usp_ProductionRouting_SyncOrderStatus
        @ProductionOrderId = @ProductionOrderId,
        @User = @User;
END;
GO


/* =========================================================
   4. FULL REPLACEMENT
   COMPLETE ROUTING STEP WITH SEQUENCE ENFORCEMENT
========================================================= */

CREATE OR ALTER PROCEDURE dbo.usp_ProductionRouting_CompleteStep
    @RoutingId BIGINT,
    @User NVARCHAR(100) = NULL,
    @Notes NVARCHAR(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @User IS NULL
        SET @User = 'system';

    DECLARE
        @ProductionOrderId BIGINT,
        @ProductionOrderLineId BIGINT;

    EXEC dbo.usp_ProductionRouting_ValidateCanComplete
        @RoutingId = @RoutingId;

    SELECT
        @ProductionOrderId = ProductionOrderId,
        @ProductionOrderLineId = ProductionOrderLineId
    FROM dbo.ProductionOrderLineRouting
    WHERE RoutingId = @RoutingId
      AND IsActive = 1;

    UPDATE dbo.ProductionOrderLineRouting
    SET
        Status = 'COMPLETE',
        StartedAt = COALESCE(StartedAt, SYSUTCDATETIME()),
        StartedBy = COALESCE(StartedBy, @User),
        CompletedAt = COALESCE(CompletedAt, SYSUTCDATETIME()),
        CompletedBy = COALESCE(CompletedBy, @User),
        Notes = COALESCE(@Notes, Notes),
        UpdatedAt = SYSUTCDATETIME(),
        UpdatedBy = @User
    WHERE RoutingId = @RoutingId
      AND IsActive = 1;

    EXEC dbo.usp_ProductionRouting_SyncLineStatus
        @ProductionOrderLineId = @ProductionOrderLineId,
        @User = @User;

    EXEC dbo.usp_ProductionRouting_SyncOrderStatus
        @ProductionOrderId = @ProductionOrderId,
        @User = @User;
END;
GO


/* =========================================================
   5. FULL REPLACEMENT
   UPDATE ROUTING STEP WITH SEQUENCE ENFORCEMENT
========================================================= */

CREATE OR ALTER PROCEDURE dbo.usp_ProductionRouting_UpdateStep
    @RoutingId BIGINT,
    @Status NVARCHAR(50),
    @AssignedTo NVARCHAR(100) = NULL,
    @Notes NVARCHAR(1000) = NULL,
    @User NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @User IS NULL
        SET @User = 'system';

    DECLARE
        @ProductionOrderId BIGINT,
        @ProductionOrderLineId BIGINT;

    IF @Status = 'IN_PROGRESS'
    BEGIN
        EXEC dbo.usp_ProductionRouting_ValidateCanStart
            @RoutingId = @RoutingId;
    END;

    IF @Status = 'COMPLETE'
    BEGIN
        EXEC dbo.usp_ProductionRouting_ValidateCanComplete
            @RoutingId = @RoutingId;
    END;

    SELECT
        @ProductionOrderId = ProductionOrderId,
        @ProductionOrderLineId = ProductionOrderLineId
    FROM dbo.ProductionOrderLineRouting
    WHERE RoutingId = @RoutingId
      AND IsActive = 1;

    IF @ProductionOrderLineId IS NULL
    BEGIN
        RAISERROR('Routing step not found.', 16, 1);
        RETURN;
    END;

    UPDATE dbo.ProductionOrderLineRouting
    SET
        Status = @Status,
        AssignedTo = @AssignedTo,
        Notes = @Notes,

        StartedAt =
            CASE
                WHEN @Status IN ('IN_PROGRESS', 'COMPLETE')
                    THEN COALESCE(StartedAt, SYSUTCDATETIME())
                ELSE StartedAt
            END,

        StartedBy =
            CASE
                WHEN @Status IN ('IN_PROGRESS', 'COMPLETE')
                    THEN COALESCE(StartedBy, @User)
                ELSE StartedBy
            END,

        CompletedAt =
            CASE
                WHEN @Status = 'COMPLETE'
                    THEN COALESCE(CompletedAt, SYSUTCDATETIME())
                WHEN @Status <> 'COMPLETE'
                    THEN NULL
                ELSE CompletedAt
            END,

        CompletedBy =
            CASE
                WHEN @Status = 'COMPLETE'
                    THEN COALESCE(CompletedBy, @User)
                WHEN @Status <> 'COMPLETE'
                    THEN NULL
                ELSE CompletedBy
            END,

        UpdatedAt = SYSUTCDATETIME(),
        UpdatedBy = @User
    WHERE RoutingId = @RoutingId
      AND IsActive = 1;

    EXEC dbo.usp_ProductionRouting_SyncLineStatus
        @ProductionOrderLineId = @ProductionOrderLineId,
        @User = @User;

    EXEC dbo.usp_ProductionRouting_SyncOrderStatus
        @ProductionOrderId = @ProductionOrderId,
        @User = @User;
END;
GO


/* =========================================================
   6. VALIDATION
========================================================= */

SELECT TOP 100
    r.RoutingId,
    r.ProductionOrderId,
    r.ProductionOrderLineId,
    pol.[LineNo],
    r.RouteSequence,
    r.DepartmentCode,
    r.Status,
    r.StartedAt,
    r.CompletedAt
FROM dbo.ProductionOrderLineRouting r
INNER JOIN dbo.ProductionOrderLine pol
    ON pol.ProductionOrderLineId = r.ProductionOrderLineId
WHERE r.IsActive = 1
ORDER BY
    r.ProductionOrderId DESC,
    pol.[LineNo],
    r.RouteSequence;
GO