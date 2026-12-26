-- Phase 1 schema. Safe to run more than once.
-- status and difference are computed by the database, so they can never
-- disagree with the quantities, whatever language the API is written in.
-- sqlcmd turns this off by default, and computed columns need it on.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
IF OBJECT_ID(N'dbo.shipments', N'U') IS NULL
CREATE TABLE dbo.shipments (
    id           int IDENTITY(1,1) NOT NULL CONSTRAINT pk_shipments PRIMARY KEY,
    po_number    varchar(30)   NOT NULL,   -- not unique: one PO can arrive in several deliveries
    expected_qty int           NOT NULL,
    received_qty int           NOT NULL,
    notes        nvarchar(500) NULL,
    received_at  datetime2(0)  NOT NULL CONSTRAINT df_shipments_received_at DEFAULT SYSUTCDATETIME(),  -- UTC
    difference   AS (received_qty - expected_qty) PERSISTED,
    status       AS (CAST(CASE WHEN received_qty < expected_qty THEN 'shortage'
                               WHEN received_qty > expected_qty THEN 'overage'
                               ELSE 'match' END AS varchar(8))) PERSISTED,
    CONSTRAINT ck_shipments_po_number    CHECK (LEN(LTRIM(po_number)) > 0),
    CONSTRAINT ck_shipments_expected_qty CHECK (expected_qty BETWEEN 1 AND 1000000),
    CONSTRAINT ck_shipments_received_qty CHECK (received_qty BETWEEN 0 AND 1000000)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'ix_shipments_received_at' AND object_id = OBJECT_ID(N'dbo.shipments'))
CREATE INDEX ix_shipments_received_at ON dbo.shipments (received_at DESC, id DESC);
GO
