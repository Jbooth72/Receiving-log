# Azure SQL: a server (the front door) and one free serverless database.

# Azure requires a server admin password while SQL logins are allowed. Nobody
# needs it, because you sign in with Entra ID, so it is generated and not saved.
ephemeral "random_password" "sql_admin" {
  length      = 32
  special     = false
  min_upper   = 2
  min_lower   = 2
  min_numeric = 2
}

resource "azurerm_mssql_server" "main" {
  name                = "sql-receiving-log-${local.suffix}"
  resource_group_name = data.azurerm_resource_group.main.name
  location            = local.location
  version             = "12.0"
  minimum_tls_version = "1.2"

  administrator_login                     = "sqladmin_unused"
  administrator_login_password_wo         = ephemeral.random_password.sql_admin.result
  administrator_login_password_wo_version = var.sql_password_version

  # You are the real admin, through your Microsoft sign-in and MFA.
  azuread_administrator {
    login_username              = var.sql_admin_name
    object_id                   = data.azurerm_client_config.current.object_id
    azuread_authentication_only = false # the app's receiving_app user has a password
  }

  tags = local.tags
}

# 0.0.0.0 is Azure's special value for "allow Azure services", not the whole
# internet. It does include other customers' Azure services, so the password
# still matters. Phase 3 replaces this with a private endpoint.
resource "azurerm_mssql_firewall_rule" "azure_services" {
  name             = "AllowAzureServices"
  server_id        = azurerm_mssql_server.main.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

resource "azapi_resource" "database" {
  type      = "Microsoft.Sql/servers/databases@2023-08-01"
  name      = "receiving-log"
  parent_id = azurerm_mssql_server.main.id
  location  = local.location
  tags      = local.tags

  body = {
    sku = {
      name     = "GP_S_Gen5" # General Purpose, Serverless
      tier     = "GeneralPurpose"
      family   = "Gen5"
      capacity = 2 # maximum vCores
    }
    properties = {
      useFreeLimit                     = true
      freeLimitExhaustionBehavior      = "AutoPause" # pause at the monthly limit, never bill
      maxSizeBytes                     = 34359738368 # 32 GB, the free maximum
      requestedBackupStorageRedundancy = "Local"
    }
  }
}
