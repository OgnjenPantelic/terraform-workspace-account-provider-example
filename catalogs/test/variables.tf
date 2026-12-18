# Inputs for the Unity Catalog objects of this environment. Types are enforced by modules/catalog.

variable "workspace_host" {
  description = "Workspace URL, e.g. https://adb-1234567890123456.7.azuredatabricks.net"
  type        = string
}

variable "workspace_profile" {
  description = "Databricks CLI profile for this workspace (null = use environment, e.g. in CI)."
  type        = string
  default     = null
}

variable "state_backend" {
  description = "Remote state location, used to read notification destination IDs from workspaces/<env>. null = skip."
  type = object({
    resource_group_name  = string
    storage_account_name = string
    container_name       = string
  })
  default = null
}

variable "notification_destination_ids" {
  description = "Extra/override notification destination name -> ID (merged over the IDs read from remote state)."
  type        = map(string)
  default     = {}
}

variable "catalogs" {
  description = "See modules/catalog/variables.tf."
  type        = any
  default     = {}
}

variable "storage_credentials" {
  description = "See modules/catalog/variables.tf."
  type        = any
  default     = {}
}

variable "external_locations" {
  description = "See modules/catalog/variables.tf."
  type        = any
  default     = {}
}

variable "volumes" {
  description = "See modules/catalog/variables.tf."
  type        = any
  default     = {}
}

variable "entity_tag_assignments" {
  description = "See modules/catalog/variables.tf."
  type        = any
  default     = []
}

variable "abac_policies" {
  description = "See modules/catalog/variables.tf."
  type        = any
  default     = {}
}

variable "schema_quality_monitors" {
  description = "See modules/catalog/variables.tf."
  type        = any
  default     = {}
}

variable "data_classification" {
  description = "See modules/catalog/variables.tf."
  type        = any
  default     = {}
}
