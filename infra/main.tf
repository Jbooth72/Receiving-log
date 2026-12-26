# Shared pieces: the existing resource group, who is running Terraform, and names.

data "azurerm_resource_group" "main" {
  name = var.resource_group_name
}

data "azurerm_client_config" "current" {}

# Many Azure names must be unique worldwide, so add a short random ending.
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

locals {
  location = data.azurerm_resource_group.main.location
  suffix   = random_string.suffix.result
  tags = {
    project     = "receiving-log"
    environment = "dev"
    managed_by  = "terraform"
  }
}

# Guardrail: refuse resources outside this region. This ID is Azure's built-in
# "Allowed locations" policy.
resource "azurerm_resource_group_policy_assignment" "allowed_locations" {
  name                 = "allowed-locations"
  display_name         = "Only allow ${local.location}"
  resource_group_id    = data.azurerm_resource_group.main.id
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/e56962a6-4747-49cd-b67b-bf8b01975c4c"
  parameters = jsonencode({
    listOfAllowedLocations = { value = [local.location] }
  })
}
