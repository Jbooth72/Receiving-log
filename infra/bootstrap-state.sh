#!/usr/bin/env bash
# Creates the private storage that holds Terraform's state, then writes
# backend.hcl and terraform.tfvars. Safe to run again, for example when Cloud
# Shell has lost your files.
set -euo pipefail
cd "$(dirname "$0")"

APP_RG="${APP_RG:-receiving-log-dev}"
STATE_RG="receiving-log-state"
CONTAINER="tfstate"

SUB_ID=$(az account show --query id -o tsv)
echo "Subscription: $(az account show --query name -o tsv)"

if ! LOCATION=$(az group show --name "$APP_RG" --query location -o tsv); then
  echo "No resource group called $APP_RG. Yours are:"
  az group list --query "[].name" -o tsv
  echo "Run again with the right name: APP_RG=<name> bash bootstrap-state.sh"
  exit 1
fi

# Built from the subscription ID, so running again finds the same account.
ACCOUNT="rlstate$(printf '%s' "$SUB_ID" | sha256sum | cut -c1-14)"

echo "Creating state storage $ACCOUNT in $STATE_RG ($LOCATION)..."
az provider register --namespace Microsoft.Storage --wait
az group create --name "$STATE_RG" --location "$LOCATION" -o none
az storage account create --name "$ACCOUNT" --resource-group "$STATE_RG" \
  --location "$LOCATION" --sku Standard_LRS --min-tls-version TLS1_2 \
  --allow-blob-public-access false --allow-shared-key-access false -o none
# Keep old copies of the state, in case one is damaged.
az storage account blob-service-properties update --account-name "$ACCOUNT" \
  --resource-group "$STATE_RG" --enable-versioning true -o none
az storage container-rm create --name "$CONTAINER" --storage-account "$ACCOUNT" \
  --resource-group "$STATE_RG" -o none

# Let you, and only you, read and write the state.
az role assignment create --role "Storage Blob Data Contributor" \
  --assignee-object-id "$(az ad signed-in-user show --query id -o tsv)" \
  --assignee-principal-type User \
  --scope "/subscriptions/$SUB_ID/resourceGroups/$STATE_RG/providers/Microsoft.Storage/storageAccounts/$ACCOUNT" \
  -o none

cat > backend.hcl <<EOF
storage_account_name = "$ACCOUNT"
container_name       = "$CONTAINER"
EOF
cat > terraform.tfvars <<EOF
resource_group_name = "$APP_RG"
sql_admin_name      = "$(az ad signed-in-user show --query userPrincipalName -o tsv)"
EOF

echo "Done. Wait two minutes for the new role to take effect, then run terraform init."
