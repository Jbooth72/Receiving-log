# Key Vault holds the one password the app needs.

resource "azurerm_key_vault" "main" {
  name                       = "kv-receiving-log-${local.suffix}"
  resource_group_name        = data.azurerm_resource_group.main.name
  location                   = local.location
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  rbac_authorization_enabled = true # access is granted with Azure roles
  soft_delete_retention_days = 7
  purge_protection_enabled   = false # turn on for production; it blocks quick rebuilds
  tags                       = local.tags
}

# You: may create and read secrets. Being Owner does not include this.
resource "azurerm_role_assignment" "me_secrets_officer" {
  scope                = azurerm_key_vault.main.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

# The function app: may read secrets, nothing else.
resource "azurerm_role_assignment" "app_secrets_user" {
  scope                = azurerm_key_vault.main.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_function_app_flex_consumption.api.identity[0].principal_id
  principal_type       = "ServicePrincipal"
}

# New roles take a little while to work, so wait before writing the secret.
resource "time_sleep" "wait_for_role" {
  depends_on      = [azurerm_role_assignment.me_secrets_officer]
  create_duration = "120s"
}

# "ephemeral" means the password exists only while Terraform runs.
# No symbols, so it is safe to pass on a command line.
ephemeral "random_password" "sql_app" {
  length      = 32
  special     = false
  min_upper   = 2
  min_lower   = 2
  min_numeric = 2
}

resource "azurerm_key_vault_secret" "sql_app_password" {
  name             = "sql-app-password"
  key_vault_id     = azurerm_key_vault.main.id
  value_wo         = ephemeral.random_password.sql_app.result # write-only: never saved in state
  value_wo_version = var.sql_password_version
  tags             = local.tags

  depends_on = [time_sleep.wait_for_role]
}
