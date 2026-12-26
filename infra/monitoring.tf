# Logs and failed requests. The caps stop a logging bug from running up a bill.

resource "azurerm_log_analytics_workspace" "main" {
  name                = "log-receiving-log-${local.suffix}"
  resource_group_name = data.azurerm_resource_group.main.name
  location            = local.location
  sku                 = "PerGB2018"
  retention_in_days   = 30
  daily_quota_gb      = 0.15 # about 4.5 GB a month at most
  tags                = local.tags
}

resource "azurerm_application_insights" "main" {
  name                 = "appi-receiving-log-${local.suffix}"
  resource_group_name  = data.azurerm_resource_group.main.name
  location             = local.location
  workspace_id         = azurerm_log_analytics_workspace.main.id
  application_type     = "web"
  retention_in_days    = 30
  daily_data_cap_in_gb = 0.15
  tags                 = local.tags
}
