# The app: a Static Web App for the page and a Function App for the API.

resource "azurerm_static_web_app" "web" {
  name                = "swa-receiving-log-${local.suffix}"
  resource_group_name = data.azurerm_resource_group.main.name
  location            = local.location
  sku_tier            = "Free"
  sku_size            = "Free"
  tags                = local.tags
}

# The Function App needs storage for its code package and its keys.
resource "azurerm_storage_account" "functions" {
  name                            = "streceivinglog${local.suffix}"
  resource_group_name             = data.azurerm_resource_group.main.name
  location                        = local.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  allow_nested_items_to_be_public = false
  tags                            = local.tags
}

resource "azurerm_storage_container" "code" {
  name                  = "function-code"
  storage_account_id    = azurerm_storage_account.functions.id
  container_access_type = "private"
}

# FC1 is Flex Consumption: pay per use, and nothing while idle.
resource "azurerm_service_plan" "api" {
  name                = "plan-receiving-log-${local.suffix}"
  resource_group_name = data.azurerm_resource_group.main.name
  location            = local.location
  os_type             = "Linux"
  sku_name            = "FC1"
  tags                = local.tags
}

resource "azurerm_function_app_flex_consumption" "api" {
  name                = "func-receiving-log-${local.suffix}"
  resource_group_name = data.azurerm_resource_group.main.name
  location            = local.location
  service_plan_id     = azurerm_service_plan.api.id

  runtime_name           = "node"
  runtime_version        = "24"
  instance_memory_in_mb  = 2048
  maximum_instance_count = 5 # caps cost if someone floods the API

  # Uses a storage key because azurerm 5.16 sets up storage incorrectly for a
  # managed identity (github.com/hashicorp/terraform-provider-azurerm/issues/29149).
  storage_container_type      = "blobContainer"
  storage_container_endpoint  = "${azurerm_storage_account.functions.primary_blob_endpoint}${azurerm_storage_container.code.name}"
  storage_authentication_type = "StorageAccountConnectionString"
  storage_access_key          = azurerm_storage_account.functions.primary_access_key

  https_only                                     = true
  webdeploy_publish_basic_authentication_enabled = false

  # Managed identity: Azure gives the app its own sign-in, with no password.
  identity {
    type = "SystemAssigned"
  }

  # The names the app code reads, from the starter kit README.
  app_settings = {
    SQL_SERVER   = azurerm_mssql_server.main.fully_qualified_domain_name
    SQL_DATABASE = azapi_resource.database.name
    SQL_USER     = "receiving_app"
    # A pointer to the secret, not the secret itself.
    SQL_PASSWORD = "@Microsoft.KeyVault(SecretUri=${azurerm_key_vault_secret.sql_app_password.versionless_id})"
  }

  site_config {
    application_insights_connection_string = azurerm_application_insights.main.connection_string
    minimum_tls_version                    = "1.2"

    # Browsers may call the API only from our own page.
    cors {
      allowed_origins = ["https://${azurerm_static_web_app.web.default_host_name}"]
    }
  }

  tags = local.tags
}
