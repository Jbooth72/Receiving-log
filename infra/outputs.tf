# Printed after apply. None of these are secret.

output "api_base_url" {
  description = "Give this to the app developer as VITE_API_BASE_URL."
  value       = "https://${azurerm_function_app_flex_consumption.api.default_hostname}/api"
}

output "web_url" {
  value = "https://${azurerm_static_web_app.web.default_host_name}"
}

output "function_app_name" {
  value = azurerm_function_app_flex_consumption.api.name
}

output "static_web_app_name" {
  value = azurerm_static_web_app.web.name
}

output "key_vault_name" {
  value = azurerm_key_vault.main.name
}

output "sql_server" {
  value = azurerm_mssql_server.main.fully_qualified_domain_name
}

output "sql_database" {
  value = azapi_resource.database.name
}
