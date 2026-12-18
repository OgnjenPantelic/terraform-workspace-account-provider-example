# Inputs for account-level and metastore-wide resources

variable "account_host" {
  description = "Account console URL."
  type        = string
  default     = "https://accounts.azuredatabricks.net"
}

variable "account_id" {
  description = "Databricks account ID."
  type        = string
}

variable "account_profile" {
  description = "Databricks CLI profile for the account provider (null = use environment, e.g. in CI)."
  type        = string
  default     = null
}

variable "metastore_workspace_host" {
  description = "URL of a workspace attached to the metastore, used for metastore-wide settings (system tables, tag policies)."
  type        = string
}

variable "metastore_workspace_profile" {
  description = "Databricks CLI profile for that workspace (null = use environment)."
  type        = string
  default     = null
}

variable "workspaces" {
  description = "Workspaces managed by this repo (key = env name) and the account groups assigned to each."
  type = map(object({
    workspace_id = number
    group_assignments = optional(map(object({
      permissions = list(string) # ["USER"] or ["ADMIN"]
    })), {})
  }))
}

variable "budgets" {
  description = "Account budgets with email alerts. Filter by workspace keys (from var.workspaces), workspace IDs and/or tags."
  type = map(object({
    monthly_threshold_usd = number
    alert_emails          = list(string)
    workspaces            = optional(list(string), []) # keys of var.workspaces
    workspace_ids         = optional(list(number), [])
    tags                  = optional(map(list(string)), {})
  }))
  default = {}

  validation {
    condition     = alltrue(flatten([for b in values(var.budgets) : [for w in b.workspaces : contains(keys(var.workspaces), w)]]))
    error_message = "budgets[*].workspaces must only contain keys of var.workspaces (e.g. dev, test, prod)."
  }
}

variable "budget_policies" {
  description = "Serverless budget policies: tags automatically applied to serverless usage."
  type = map(object({
    custom_tags   = map(string)
    workspaces    = optional(list(string), []) # keys of var.workspaces; empty = usable in any workspace
    workspace_ids = optional(list(number), [])
  }))
  default = {}

  validation {
    condition     = alltrue(flatten([for p in values(var.budget_policies) : [for w in p.workspaces : contains(keys(var.workspaces), w)]]))
    error_message = "budget_policies[*].workspaces must only contain keys of var.workspaces (e.g. dev, test, prod)."
  }
}

variable "system_schemas" {
  description = "System schemas to enable metastore-wide, e.g. [\"access\", \"compute\", \"lakeflow\", \"query\"]."
  type        = list(string)
  default     = []
}

variable "tag_policies" {
  description = "Governed tag policies (key = tag key). Account-wide."
  type = map(object({
    description = optional(string)
    values      = optional(list(string), [])
  }))
  default = {}
}
