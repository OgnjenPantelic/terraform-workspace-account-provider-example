# Inputs for the Unity Catalog objects of one environment: catalogs, storage, volumes, tags, ABAC, data quality

variable "catalogs" {
  description = "Catalogs to create, with their schemas, grants and optional extra workspace bindings."
  type = map(object({
    comment        = optional(string)
    storage_root   = optional(string) # required if the metastore has no default storage
    isolated       = optional(bool, true)
    properties     = optional(map(string), {})
    grants         = optional(map(list(string)), {}) # principal -> privileges
    extra_bindings = optional(map(string), {})       # workspace_id -> BINDING_TYPE_READ_WRITE | BINDING_TYPE_READ_ONLY
    schemas = optional(map(object({
      comment = optional(string)
      grants  = optional(map(list(string)), {})
    })), {})
  }))
  default = {}
}

variable "storage_credentials" {
  description = "UC storage credentials. Azure: access_connector_id (+ optional managed_identity_id)."
  type = map(object({
    comment             = optional(string)
    access_connector_id = optional(string)
    managed_identity_id = optional(string)
    aws_role_arn        = optional(string)
    read_only           = optional(bool, false)
    isolated            = optional(bool, true)
    grants              = optional(map(list(string)), {})
  }))
  default = {}
}

variable "external_locations" {
  description = "UC external locations (url = abfss://container@account.dfs.core.windows.net/path)."
  type = map(object({
    url        = string
    credential = string # key in var.storage_credentials
    comment    = optional(string)
    read_only  = optional(bool, false)
    isolated   = optional(bool, true)
    grants     = optional(map(list(string)), {})
  }))
  default = {}
}

variable "volumes" {
  description = "UC volumes keyed by \"<catalog>.<schema>.<volume>\" (schema must exist in var.catalogs)."
  type = map(object({
    volume_type      = optional(string, "MANAGED") # MANAGED | EXTERNAL
    storage_location = optional(string)            # required for EXTERNAL, inside an external location
    comment          = optional(string)
    grants           = optional(map(list(string)), {})
  }))
  default = {}
}

variable "entity_tag_assignments" {
  description = "Governed tags assigned to UC entities. entity_type: catalogs | schemas | tables | columns | volumes."
  type = list(object({
    entity_type = string
    entity_name = string
    tag_key     = string
    tag_value   = optional(string)
  }))
  default = []
}

variable "abac_policies" {
  description = "Tag-driven row filter / column mask policies. The UDF (function_name) must already exist in UC."
  type = map(object({
    on_securable_type     = string # CATALOG | SCHEMA | TABLE
    on_securable_fullname = string
    policy_type           = string # POLICY_TYPE_COLUMN_MASK | POLICY_TYPE_ROW_FILTER
    function_name         = string # catalog.schema.function
    to_principals         = list(string)
    except_principals     = optional(list(string), [])
    when_condition        = optional(string)
    match_condition       = string
    extra_constants       = optional(list(string), [])
    comment               = optional(string)
  }))
  default = {}
}

variable "schema_quality_monitors" {
  description = "Schema-level anomaly detection monitors, keyed by \"<catalog>.<schema>\" (must exist in var.catalogs)."
  type = map(object({
    excluded_table_full_names = optional(list(string), [])
    alert_user_ids            = optional(list(number), [])
    alert_destination_ids     = optional(list(string), [])
    alert_destinations        = optional(list(string), []) # names in var.notification_destination_ids (Slack/Teams/webhook only, NOT email)
  }))
  default = {}

  validation {
    condition = alltrue(flatten([
      for m in values(var.schema_quality_monitors) : [for d in m.alert_destinations : contains(keys(var.notification_destination_ids), d)]
    ]))
    error_message = "Every alert_destinations name must exist in notification_destination_ids. Apply workspaces/<env> first and set state_backend, or pass the IDs explicitly."
  }
}

variable "data_classification" {
  description = "Data Classification per catalog (key = catalog name). Leave included/excluded empty to scan all schemas."
  type = map(object({
    included_schemas = optional(list(string), [])
    excluded_schemas = optional(list(string), [])
    auto_tag_classes = optional(list(string), [])
  }))
  default = {}
}

variable "notification_destination_ids" {
  description = "Notification destination name -> ID, used to resolve alert_destinations. Usually read from the workspaces/<env> state."
  type        = map(string)
  default     = {}
}
