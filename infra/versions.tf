# Which Terraform and which providers (Azure plugins) this project uses.
terraform {
  required_version = ">= 1.11" # 1.11 added write-only values, which keep passwords out of state

  required_providers {
    # Main Azure provider.
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
    # Talks to Azure's API directly. Used only for the free database setting,
    # which azurerm does not offer yet.
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.14"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.13"
    }
  }

  # State lives in Blob Storage. bootstrap-state.sh creates it and writes the
  # rest of these settings to backend.hcl.
  backend "azurerm" {
    key              = "receiving-log-dev.tfstate"
    use_azuread_auth = true # sign in as yourself, not with a storage key
  }
}

# The subscription comes from ARM_SUBSCRIPTION_ID, so its ID is not in GitHub.
provider "azurerm" {
  # A new subscription must switch on each Azure service once.
  resource_provider_registrations = "none"
  resource_providers_to_register = [
    "Microsoft.App",
    "Microsoft.Insights",
    "Microsoft.KeyVault",
    "Microsoft.OperationalInsights",
    "Microsoft.PolicyInsights",
    "Microsoft.Sql",
    "Microsoft.Storage",
    "Microsoft.Web",
  ]

  features {
    key_vault {
      purge_soft_delete_on_destroy = true # lets you destroy and rebuild freely in dev
    }
  }
}

provider "azapi" {}
