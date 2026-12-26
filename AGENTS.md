# Instructions for coding agents

Warehouse receiving log. A user logs a shipment (PO number, expected quantity, received quantity) and sees whether it was a shortage, an overage or a match. All data is invented. This repository is public.

## Source of truth

`README.md`, `openapi.yaml` and the scripts in `db/` define what to build. If code and these files disagree, the code is wrong. If this file disagrees with them, stop and ask.

Do not change the API contract, the database schema or anything in `infra/` as part of app work. Propose the change to both owners first, then make it in its own pull request.

## Who owns what

| Path | Owner |
| --- | --- |
| `api/`, `web/` | App developer |
| `infra/` | Cloud owner (Jbooth72) |
| `db/`, `openapi.yaml`, `README.md`, `AGENTS.md`, `CLAUDE.md` | Shared: both approve changes |

Stay in the folders your side owns. If the app needs something in Azure, open an issue. Nobody changes Azure resources by hand in the portal.

## Stack

- `api/`: Azure Functions, Node.js 24, TypeScript, hosted on Flex Consumption
- `web/`: React, TypeScript and Vite, hosted on Azure Static Web Apps (Free plan)
- Database: Azure SQL, serverless
- `infra/`: Terraform

## API rules

- Implement the three endpoints in `openapi.yaml`: `GET /health`, `POST /shipments` and `GET /shipments`.
- Keep the default `/api` route prefix. Do not set `routePrefix` in `host.json`.
- `GET /health` needs no key and must not touch the database. The shipment endpoints require a function key.
- Always use query parameters. Never build SQL from user input.
- Insert only the PO number, quantities and notes. Read `status` and `difference` back from the database, and never calculate them in code.
- The same PO number can be logged more than once. Do not reject or merge repeats.
- There are no edits or deletes in Phase 1. The app's database user can only read and add shipments.
- The database can pause when idle and rejects connections while it wakes. Retry connecting, with increasing waits, for about a minute, then return an error.
- Never retry an insert that may have reached the database, because that logs the shipment twice.
- Validate input against `openapi.yaml` and return its `{ "error": "..." }` shape for a 400.
- Do not log passwords, function keys or connection strings.

## Web rules

- Build a responsive form to log a shipment, and a list of recent shipments.
- Call the Function App directly at `VITE_API_BASE_URL`, which already ends in `/api`.
- Everything in a `VITE_` variable is public. Never put a key or password in one.
- The user types in their function key. Hold it in memory only, never in browser storage, cookies or a URL, and send it in the `x-functions-key` header.
- Show a "waking up the database" message while a slow first request is running.

## Settings

The API reads `SQL_SERVER`, `SQL_DATABASE`, `SQL_USER`, `SQL_PASSWORD` and `APPLICATIONINSIGHTS_CONNECTION_STRING` from environment variables. In Azure, Terraform sets them and the password comes from Key Vault, so the app needs no Key Vault code.

For local work, put them in `api/local.settings.json`, which stays out of git, and allow `http://localhost:5173` for CORS there. In Azure, Terraform sets CORS.

Never commit a password, key, connection string, `.tfvars` file or Terraform state.

## Tests

- Run tests against SQL Server 2022 in a local container. Setup is under "Local database" in `README.md`. Never test against the Azure database.
- Cover shortage, overage, match, repeat deliveries of one PO, and invalid input.
- When `api/` and `web/` are created, add their install, build and test commands and their output folders to this section.

## Working together

- Use a feature branch and a pull request for every change. Never push to `main`.
- Keep a pull request to one side's folders where possible.
- Phase 1 is deployed by hand by the cloud owner. Do not add deployment workflows.
- Leave these for later phases: dashboard, email alerts and automatic deployment (Phase 2), returns tracking and user logins (Phase 3).
