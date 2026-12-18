# Inputs for one workspace: compute policies, SQL warehouses, secrets, entitlements, notification destinations

variable "cluster_policies" {
  description = "Compute policies: definition as a JSON string (or a policy family), and the groups granted CAN_USE."
  type = map(object({
    description           = optional(string)
    definition_json       = optional(string)
    policy_family_id      = optional(string)
    max_clusters_per_user = optional(number)
    can_use_groups        = optional(list(string), [])
  }))
  default = {}
}

variable "sql_warehouses" {
  description = "SQL warehouses with CAN_USE / CAN_MANAGE groups."
  type = map(object({
    cluster_size      = optional(string, "2X-Small")
    serverless        = optional(bool, true)
    min_num_clusters  = optional(number, 1)
    max_num_clusters  = optional(number, 1)
    auto_stop_mins    = optional(number, 10)
    tags              = optional(map(string), {})
    can_use_groups    = optional(list(string), [])
    can_manage_groups = optional(list(string), [])
  }))
  default = {}
}

variable "secret_scopes" {
  description = "Databricks-backed secret scopes with ACLs (principal -> READ | WRITE | MANAGE)."
  type = map(object({
    acls = optional(map(string), {})
  }))
  default = {}
}

variable "secrets" {
  description = "Secret values keyed by \"<scope>/<key>\"."
  type        = map(string)
  default     = {}
  sensitive   = true
}

variable "group_entitlements" {
  description = "Entitlements per group (group must already be assigned to the workspace)."
  type = map(object({
    workspace_access           = optional(bool, true)
    databricks_sql_access      = optional(bool, true)
    allow_cluster_create       = optional(bool, false)
    allow_instance_pool_create = optional(bool, false)
  }))
  default = {}
}

variable "notification_destinations" {
  description = "Notification destinations. type: EMAIL | SLACK | MICROSOFT_TEAMS | GENERIC_WEBHOOK."
  type = map(object({
    type      = string
    addresses = optional(list(string), []) # EMAIL only
  }))
  default = {}

  validation {
    condition     = alltrue([for k, d in var.notification_destinations : d.type == "EMAIL" || contains(keys(var.notification_webhook_urls), k)])
    error_message = "Every SLACK / MICROSOFT_TEAMS / GENERIC_WEBHOOK destination needs a URL in notification_webhook_urls (TF_VAR_notification_webhook_urls)."
  }
}

variable "notification_webhook_urls" {
  description = "Webhook URLs keyed by destination name. Ephemeral: never stored in plan or state."
  type        = map(string)
  default     = {}
  sensitive   = true
  ephemeral   = true
}

variable "notification_webhook_version" {
  description = "Increment to push new webhook URLs (Terraform can't detect changes to write-only values)."
  type        = number
  default     = 1
}
