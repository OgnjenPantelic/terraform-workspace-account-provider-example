# Inputs for this workspace. Types are enforced by modules/workspace-config.

variable "workspace_host" {
  description = "Workspace URL, e.g. https://adb-1234567890123456.7.azuredatabricks.net"
  type        = string
}

variable "workspace_profile" {
  description = "Databricks CLI profile for this workspace (null = use environment, e.g. in CI)."
  type        = string
  default     = null
}

variable "cluster_policies" {
  description = "See modules/workspace-config/variables.tf."
  type        = any
  default     = {}
}

variable "sql_warehouses" {
  description = "See modules/workspace-config/variables.tf."
  type        = any
  default     = {}
}

variable "secret_scopes" {
  description = "See modules/workspace-config/variables.tf."
  type        = any
  default     = {}
}

variable "group_entitlements" {
  description = "See modules/workspace-config/variables.tf."
  type        = any
  default     = {}
}

variable "notification_destinations" {
  description = "See modules/workspace-config/variables.tf."
  type        = any
  default     = {}
}

variable "secrets" {
  description = "Secret values keyed by \"<scope>/<key>\". Pass via TF_VAR_secrets, never in tfvars."
  type        = map(string)
  default     = {}
  sensitive   = true
}

variable "notification_webhook_urls" {
  description = "Webhook URLs keyed by destination name. Pass via TF_VAR_notification_webhook_urls."
  type        = map(string)
  default     = {}
  sensitive   = true
  ephemeral   = true
}

variable "notification_webhook_version" {
  description = "Increment to push new webhook URLs."
  type        = number
  default     = 1
}
