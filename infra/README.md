# Receiving log infrastructure

Terraform for Phase 1. It builds 17 items in the existing `receiving-log-dev` resource group.

Terraform's state is private because it contains a storage key. It lives in a separate resource group, `receiving-log-state`. Never commit `*.tfstate`, `*.tfvars` or `tfplan`.

## Before you start

- You must be **Owner** of the subscription, because this grants roles.
- Open [Cloud Shell](https://shell.azure.com) and choose **Bash**. It already has every tool used here.
- Cloud Shell closes after 20 idle minutes and may delete your files. That is fine: get the files again and repeat step 1.

## 1. Set up the state storage

```bash
cd ~
git clone https://github.com/Jbooth72/Receiving-log.git
cd Receiving-log/infra
bash bootstrap-state.sh
```

Wait two minutes, then:

```bash
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
terraform init -backend-config=backend.hcl
```

If `init` says 403, the new role is not active yet. Wait a minute and run it again. `init` also creates `.terraform.lock.hcl`, which you should commit.

## 2. Preview

```bash
terraform plan -out=tfplan
```

This changes no app resources, though it does switch on the Azure services the project uses. The first time, expect `Plan: 17 to add, 0 to change, 0 to destroy`. Stop if it wants to change or destroy anything.

## 3. Build

```bash
terraform apply tfplan
```

If it stops partway, fix the cause, then repeat steps 2 and 3. Terraform carries on from where it stopped.

Check that the database is on the free offer. This must print `true`:

```bash
az sql db show -g receiving-log-dev -n "$(terraform output -raw sql_database)" \
  -s "$(terraform output -raw sql_server | cut -d. -f1)" --query useFreeLimit
```

## 4. Create the table and the app's database user

```bash
SQL_SERVER=$(terraform output -raw sql_server)
SQL_DB=$(terraform output -raw sql_database)
APP_PASSWORD=$(az keyvault secret show --vault-name "$(terraform output -raw key_vault_name)" \
  --name sql-app-password --query value -o tsv)

# Sign in to the database as yourself, with a short-lived token
TOKEN=$(mktemp)
az account get-access-token --resource https://database.windows.net --query accessToken -o tsv \
  | tr -d '\n' | iconv -f ascii -t UTF-16LE > "$TOKEN"

for f in 001_schema 002_fake_data 003_app_user; do
  sqlcmd -S "$SQL_SERVER" -d "$SQL_DB" -G -P "$TOKEN" -l 60 -b \
    -v AppPassword="$APP_PASSWORD" -i "../db/$f.sql" || break
done
rm "$TOKEN"
unset APP_PASSWORD
```

If the first connection fails, the database was asleep. Wait a minute and paste the block again. The scripts are safe to repeat.

## 5. Load the password into the app

```bash
az functionapp restart -g receiving-log-dev -n "$(terraform output -raw function_app_name)"
terraform output
```

Send `api_base_url` and `web_url` to the app developer. Both addresses stay empty until the app is deployed.

## Remove everything

```bash
terraform destroy
```

This deletes the app and its data. It keeps both resource groups and the state storage.

## Change the database password

1. Add 1 to `sql_password_version` in `variables.tf`, then plan and apply.
2. Repeat step 4, but instead of the `for` loop run:

   ```bash
   sqlcmd -S "$SQL_SERVER" -d "$SQL_DB" -G -P "$TOKEN" -l 60 -b \
     -Q "ALTER USER receiving_app WITH PASSWORD = '$APP_PASSWORD'"
   ```

3. Repeat step 5.

## Known limits in Phase 1

- **SQL firewall:** any Azure service can reach the server's sign-in, including other customers'. Phase 3 fixes this with a private endpoint.
- **Storage key:** the function app reaches its own storage with a key, because azurerm 5.16 sets up storage incorrectly for a managed identity ([issue 29149](https://github.com/hashicorp/terraform-provider-azurerm/issues/29149)).
- **Contributor role:** anyone with it on `receiving-log-dev` can change or delete these resources, though not read Key Vault secrets.
