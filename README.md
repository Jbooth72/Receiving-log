# Receiving-log
Warehouse receiving log that flags shipment shortages and overages. Built with Azure Functions, Azure SQL, Key Vault and Terraform.

## Phase 1 starter kit

Log a shipment (PO number, expected quantity, received quantity) and see whether it was a **shortage**, an **overage** or a **match**. All data is invented.

This kit is what the app code and the cloud setup both build on. The app itself is not written yet. The stack, conventions and who owns which folder are in `AGENTS.md`.

| File | What it is |
| --- | --- |
| `openapi.yaml` | The API the app must provide. Paste it into editor.swagger.io to browse it. |
| `db/001_schema.sql` | The shipments table. The database works out the flag and the difference. |
| `db/002_fake_data.sql` | Eight invented shipments, added only if the table is empty. |
| `db/003_app_user.sql` | A database login for the API that can only read and add shipments. |

### For whoever writes the app

1. Use the agreed stack: Node.js 24 with TypeScript for the API, React with TypeScript and Vite for the page.
2. Build the three endpoints in `openapi.yaml`: `GET /health`, `POST /shipments` and `GET /shipments`.
3. Add one page with a form to log a shipment and a list of recent ones.

Things to know:

- Insert only the PO number, quantities and notes, then read `status` and `difference` back. Do not recalculate them.
- Use query parameters, never SQL built from user text.
- Read settings from environment variables. Never commit a password.
- A paused serverless database rejects the first connection while it wakes. Retry for about a minute.
- The same PO can be logged more than once, because one order can arrive in several deliveries. Each delivery is flagged on its own.
- There are no edits or deletes in Phase 1.

### Local database

Develop and test against SQL Server 2022 in a container, never the Azure database. These commands use Podman; Docker takes the same arguments. Run them from the repository root, and make up your own two passwords (at least 8 characters, mixing upper case, lower case, digits and symbols).

```
export SA_PASSWORD='<make one up>' APP_PASSWORD='<make another up>'

podman run -d --name receiving-sql -p 1433:1433 \
  -e ACCEPT_EULA=Y -e MSSQL_SA_PASSWORD="$SA_PASSWORD" \
  -v "$PWD/db:/db:ro,Z" mcr.microsoft.com/mssql/server:2022-latest

sql() { podman exec receiving-sql /opt/mssql-tools18/bin/sqlcmd -C -b -S localhost -U sa -P "$SA_PASSWORD" "$@"; }

# Wait a few seconds for SQL Server to start, then run this once.
# Contained database login is what lets 003 create a user with its own password.
sql -Q "EXEC sp_configure 'contained database authentication', 1; RECONFIGURE;"
sql -Q "CREATE DATABASE receiving CONTAINMENT = PARTIAL;"

sql -d receiving -i /db/001_schema.sql
sql -d receiving -i /db/002_fake_data.sql
sql -d receiving -v AppPassword="$APP_PASSWORD" -i /db/003_app_user.sql
```

The API then connects to server `localhost`, database `receiving`, user `receiving_app` and the app password. The container uses a self-signed certificate, so trust it locally only, never in Azure.

### For the cloud side

App settings for the function app:

| Setting | Value |
| --- | --- |
| `SQL_SERVER` | `<server>.database.windows.net` |
| `SQL_DATABASE` | The database name |
| `SQL_USER` | `receiving_app` |
| `SQL_PASSWORD` | `@Microsoft.KeyVault(SecretUri=https://<vault>.vault.azure.net/secrets/sql-app-password)` |
| `APPLICATIONINSIGHTS_CONNECTION_STRING` | From Application Insights, for logs |

The function app also needs its usual storage settings.

- **Key Vault secret:** one, named `sql-app-password`.
- **Access:** give the function app a managed identity with the **Key Vault Secrets User** role on the vault. See [Key Vault references](https://learn.microsoft.com/en-us/azure/app-service/app-service-key-vault-references).
- **Hosting:** Flex Consumption is [Microsoft's recommended serverless plan](https://learn.microsoft.com/en-us/azure/azure-functions/flex-consumption-plan). On it, set the language in the plan's runtime block, not with `FUNCTIONS_WORKER_RUNTIME`. The API uses Node.js 24.
- **Firewall:** the function app must be able to reach the SQL server.
- **Database setup:** run the three `db` files in order, connected to the app database as an admin. Pass the third one the same password as the Key Vault secret:

  ```
  sqlcmd -S <server>.database.windows.net -d <database> -G -v AppPassword="<password>" -i db/003_app_user.sql
  ```

- **Terraform state** holds any secret Terraform creates, so keep the state file out of GitHub.

### Known limit in Phase 1

There are no user logins until Phase 3. A function key protects the shipment endpoints, but anyone who has the key can use them. Do not build the key into the web page, because visitors could read it there. Have the user enter it.
