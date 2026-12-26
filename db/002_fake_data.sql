-- Invented data for demos. Only fills an empty table.
-- sqlcmd turns this off by default, and computed columns need it on.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
IF NOT EXISTS (SELECT 1 FROM dbo.shipments)
INSERT INTO dbo.shipments (po_number, expected_qty, received_qty, notes, received_at) VALUES
('PO-90001', 120, 120, NULL,                                 '2026-12-14T13:05:00'),
('PO-90002',  48,  45, N'Three cartons missing from pallet', '2026-12-14T15:40:00'),
('PO-90003', 200, 206, N'Extra carton of six',               '2026-12-15T12:20:00'),
('PO-90004',  60,  60, NULL,                                 '2026-12-16T14:10:00'),
('PO-90005', 500, 250, N'First of two deliveries',           '2026-12-17T13:30:00'),
('PO-90006',  24,   0, N'Truck arrived without this PO',     '2026-12-18T16:00:00'),
('PO-90007',  75,  75, NULL,                                 '2026-12-21T12:45:00'),
('PO-90008',  36,  40, NULL,                                 '2026-12-22T14:55:00');
GO
