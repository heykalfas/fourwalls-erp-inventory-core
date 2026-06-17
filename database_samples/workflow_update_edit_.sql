USE [4WallsInventory];
GO

PRINT '============================================================';
PRINT 'Step 2A - Quote status';
PRINT '============================================================';

SELECT
    sqh.SpreadsheetQuoteId,
    sqh.QuoteNumber,
    sqh.EstimateNumber,
    sqh.CustomerName,
    sqh.ProjectName,
    sqh.[Status] AS QuoteStatus,
    sqh.UpdatedAt
FROM dbo.SpreadsheetQuoteHeader sqh
WHERE sqh.SpreadsheetQuoteId = 9
   OR sqh.QuoteNumber = 'SQ-000009'
   OR sqh.EstimateNumber = '987654';

PRINT '============================================================';
PRINT 'Step 2B - Sales Order workflow status';
PRINT '============================================================';

SELECT
    so.SalesOrderId,
    so.SalesOrderNumber,
    so.SpreadsheetQuoteId,
    so.QuoteNumber,
    so.ProjectName,
    so.[Status],
    so.CreatedAt,
    so.UpdatedAt
FROM dbo.SalesOrder so
WHERE so.SalesOrderNumber = 'SO-2026-000014'
   OR so.SpreadsheetQuoteId = 9
   OR so.QuoteNumber = 'SQ-000009'
ORDER BY so.SalesOrderId DESC;

PRINT '============================================================';
PRINT 'Step 2C - Sales Order lines workflow status';
PRINT '============================================================';

SELECT
    sol.SalesOrderLineId,
    sol.SalesOrderId,
    sol.SpreadsheetQuoteLineId,
    sol.ProductionStatus,
    sol.ShippingStatus,
    sol.PreflightStatus,
    sol.PrintStatus,
    sol.FinishStatus,
    sol.PackStatus,
    sol.ShipStatus,
    sol.ProductionStartedAt,
    sol.ProductionCompletedAt
FROM dbo.SalesOrderLine sol
INNER JOIN dbo.SalesOrder so
    ON so.SalesOrderId = sol.SalesOrderId
WHERE so.SalesOrderNumber = 'SO-2026-000014'
   OR so.SpreadsheetQuoteId = 9
   OR so.QuoteNumber = 'SQ-000009'
ORDER BY sol.SalesOrderLineId;

PRINT '============================================================';
PRINT 'Step 2D - Production Order workflow status';
PRINT '============================================================';

SELECT
    po.ProductionOrderId,
    po.ProductionNumber,
    po.ProductionOrderNumber,
    po.SalesOrderId,
    so.SalesOrderNumber,
    so.SpreadsheetQuoteId,
    so.QuoteNumber,
    po.[Status],
    po.PromiseStatus
FROM dbo.ProductionOrder po
LEFT JOIN dbo.SalesOrder so
    ON so.SalesOrderId = po.SalesOrderId
WHERE po.ProductionOrderNumber = 'PO-2026-000017'
   OR po.ProductionNumber = 'PO-2026-000017'
   OR so.SalesOrderNumber = 'SO-2026-000014'
   OR so.SpreadsheetQuoteId = 9
   OR so.QuoteNumber = 'SQ-000009'
ORDER BY po.ProductionOrderId DESC;

PRINT '============================================================';
PRINT 'Step 2E - Production Order lines workflow status';
PRINT '============================================================';

SELECT
    pol.ProductionOrderLineId,
    pol.ProductionOrderId,
    po.ProductionOrderNumber,
    pol.SalesOrderLineId,
    pol.SpreadsheetQuoteLineId,
    pol.[Status],
    pol.ProductionNotes
FROM dbo.ProductionOrderLine pol
INNER JOIN dbo.ProductionOrder po
    ON po.ProductionOrderId = pol.ProductionOrderId
LEFT JOIN dbo.SalesOrder so
    ON so.SalesOrderId = po.SalesOrderId
WHERE po.ProductionOrderNumber = 'PO-2026-000017'
   OR po.ProductionNumber = 'PO-2026-000017'
   OR so.SalesOrderNumber = 'SO-2026-000014'
   OR so.SpreadsheetQuoteId = 9
   OR so.QuoteNumber = 'SQ-000009'
ORDER BY pol.ProductionOrderLineId;

PRINT '============================================================';
PRINT 'Step 2F - Shipment workflow status';
PRINT '============================================================';

SELECT
    sh.ShipmentId,
    sh.ShipmentNumber,
    sh.ProductionOrderId,
    po.ProductionOrderNumber,
    sh.SalesOrderId,
    so.SalesOrderNumber,
    so.SpreadsheetQuoteId,
    so.QuoteNumber,
    sh.[Status]
FROM dbo.Shipment sh
LEFT JOIN dbo.ProductionOrder po
    ON po.ProductionOrderId = sh.ProductionOrderId
LEFT JOIN dbo.SalesOrder so
    ON so.SalesOrderId = sh.SalesOrderId
WHERE sh.ShipmentNumber = 'SHIP-2026-000008'
   OR po.ProductionOrderNumber = 'PO-2026-000017'
   OR so.SalesOrderNumber = 'SO-2026-000014'
   OR so.SpreadsheetQuoteId = 9
   OR so.QuoteNumber = 'SQ-000009'
ORDER BY sh.ShipmentId DESC;

PRINT '============================================================';
PRINT 'Step 2G - Shipment lines workflow status';
PRINT '============================================================';

SELECT
    sl.ShipmentLineId,
    sl.ShipmentId,
    sh.ShipmentNumber,
    sl.ProductionOrderLineId,
    sl.[Status]
FROM dbo.ShipmentLine sl
INNER JOIN dbo.Shipment sh
    ON sh.ShipmentId = sl.ShipmentId
LEFT JOIN dbo.ProductionOrder po
    ON po.ProductionOrderId = sh.ProductionOrderId
LEFT JOIN dbo.SalesOrder so
    ON so.SalesOrderId = sh.SalesOrderId
WHERE sh.ShipmentNumber = 'SHIP-2026-000008'
   OR po.ProductionOrderNumber = 'PO-2026-000017'
   OR so.SalesOrderNumber = 'SO-2026-000014'
   OR so.SpreadsheetQuoteId = 9
   OR so.QuoteNumber = 'SQ-000009'
ORDER BY sl.ShipmentLineId;

PRINT '============================================================';
PRINT 'Step 2H - Shipment post audit';
PRINT '============================================================';

SELECT
    spa.ShipmentPostAuditId,
    spa.ShipmentId,
    spa.ShipmentNumber,
    spa.ProductionOrderId,
    spa.ProductionOrderNumber,
    spa.SalesOrderId,
    spa.SalesOrderNumber,
    spa.StatusAtPost,
    spa.ShipmentGateStatus,
    spa.ShipmentGateMessage
FROM dbo.ShipmentPostAudit spa
WHERE spa.ShipmentNumber = 'SHIP-2026-000008'
   OR spa.ProductionOrderNumber = 'PO-2026-000017'
   OR spa.SalesOrderNumber = 'SO-2026-000014'
ORDER BY spa.ShipmentPostAuditId DESC;
GO