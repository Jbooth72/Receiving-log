-- Least-privilege login for the API: it can read and add shipments, nothing else.
-- Run while connected to the app database as an admin.
-- Pass the password in; never save it in this file:
--   sqlcmd ... -v AppPassword="<the same password stored in Key Vault>" -i 003_app_user.sql
IF USER_ID(N'receiving_app') IS NULL
CREATE USER receiving_app WITH PASSWORD = N'$(AppPassword)';
GO
GRANT SELECT, INSERT ON dbo.shipments TO receiving_app;
GO
