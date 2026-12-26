variable "resource_group_name" {
  description = "The resource group that already exists. Terraform reads it and never creates or deletes it."
  type        = string
  default     = "receiving-log-dev"
}

variable "sql_admin_name" {
  description = "Your Entra sign-in name, shown as the SQL admin. bootstrap-state.sh writes it to terraform.tfvars."
  type        = string
}

variable "sql_password_version" {
  description = "Add 1 to generate new SQL passwords. Then update the database user too (see README)."
  type        = number
  default     = 1
}
