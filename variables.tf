# Input variables: defines the configuration structure for every module (see terraform.tfvars.example)

############################################
# Connection
############################################

variable "account_host" {
  description = "Account console URL. Azure: https://accounts.azuredatabricks.net, AWS: https://accounts.cloud.databricks.com, GCP: https://accounts.gcp.databricks.com"
  type        = string
  default     = "https://accounts.azuredatabricks.net"
}

variable "account_id" {
  description = "Databricks account ID."
  type        = string
}

variable "account_profile" {
  description = "Databricks CLI profile for the account provider (null = use environment variables)."
  type        = string
  default     = null
}

variable "workspace_host" {
  description = "Workspace URL, e.g. https://adb-1234567890123456.7.azuredatabricks.net"
  type        = string
}

variable "workspace_profile" {
  description = "Databricks CLI profile for the workspace provider (null = use environment variables)."
  type        = string
  default     = null
}

variable "workspace_id" {
  description = "Numeric ID of the workspace managed by this configuration."
  type        = number
}

############################################
# Billing: budgets & budget policies (account level)
############################################

variable "budgets" {
  description = "Account budgets with email alerts. Filter by workspace IDs and/or tags."
  type = map(object({
    monthly_threshold_usd = number
    alert_emails          = list(string)
    workspace_ids         = optional(list(number), [])
    tags                  = optional(map(list(string)), {}) # tag key -> allowed values
  }))
  default = {}
}

variable "budget_policies" {
  description = "Serverless budget policies: tags automatically applied to serverless usage."
  type = map(object({
    custom_tags   = map(string)
    workspace_ids = optional(list(number), []) # empty = usable in any workspace
  }))
  default = {}
}

############################################
# Identity: workspace assignment (account level)
############################################

variable "workspace_group_assignments" {
  description = "Account-level groups to assign to the workspace, with USER or ADMIN permission."
  type = map(object({
    permissions = list(string) # ["USER"] or ["ADMIN"]
  }))
  default = {}
}

############################################
# Unity Catalog: catalogs, schemas, bindings, grants
############################################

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

############################################
# Data quality & classification
############################################

variable "schema_quality_monitors" {
  description = "Schema-level anomaly detection monitors, keyed by \"<catalog>.<schema>\" (must exist in var.catalogs)."
  type = map(object({
    excluded_table_full_names = optional(list(string), [])
    alert_user_ids            = optional(list(number), [])
    alert_destination_ids     = optional(list(string), [])
    alert_destinations        = optional(list(string), []) # names from var.notification_destinations (Slack/Teams/webhook only, NOT email)
  }))
  default = {}
}

variable "data_classification" {
  description = "Data Classification per catalog (key = catalog name). Leave included/excluded empty to scan all schemas."
  type = map(object({
    included_schemas = optional(list(string), [])
    excluded_schemas = optional(list(string), [])
    auto_tag_classes = optional(list(string), []) # e.g. ["class.email_address", "class.credit_card"] (Public Preview)
  }))
  default = {}
}

############################################
# Governed tags
############################################

variable "tag_policies" {
  description = "Governed tag policies (key = tag key)."
  type = map(object({
    description = optional(string)
    values      = optional(list(string), []) # empty = key-only governed tag
  }))
  default = {}
}

variable "entity_tag_assignments" {
  description = "Tags assigned to UC entities. entity_type: catalogs | schemas | tables | columns | volumes."
  type = list(object({
    entity_type = string
    entity_name = string
    tag_key     = string
    tag_value   = optional(string)
  }))
  default = []
}

############################################
# Secrets
############################################

variable "secret_scopes" {
  description = "Databricks-backed secret scopes with ACLs (principal -> READ | WRITE | MANAGE)."
  type = map(object({
    acls = optional(map(string), {})
  }))
  default = {}
}

variable "secrets" {
  description = "Secret values keyed by \"<scope>/<key>\". Pass via TF_VAR_secrets or a non-committed tfvars file."
  type        = map(string)
  default     = {}
  sensitive   = true
}

############################################
# Compute policies
############################################

variable "cluster_policies" {
  description = "Compute policies: definition as a JSON string (or a policy family), and the groups granted CAN_USE."
  type = map(object({
    description           = optional(string)
    definition_json       = optional(string) # policy definition JSON
    policy_family_id      = optional(string)
    max_clusters_per_user = optional(number)
    can_use_groups        = optional(list(string), [])
  }))
  default = {}
}

############################################
# Storage: credentials, external locations, volumes
############################################

variable "storage_credentials" {
  description = "UC storage credentials. Azure: access_connector_id (+ optional managed_identity_id). AWS: aws_role_arn."
  type = map(object({
    comment             = optional(string)
    access_connector_id = optional(string)
    managed_identity_id = optional(string)
    aws_role_arn        = optional(string)
    read_only           = optional(bool, false)
    isolated            = optional(bool, true)
    grants              = optional(map(list(string)), {}) # e.g. { "platform-admins" = ["CREATE_EXTERNAL_LOCATION"] }
  }))
  default = {}
}

variable "external_locations" {
  description = "UC external locations (url = abfss://container@account.dfs.core.windows.net/path, s3://..., gs://...)."
  type = map(object({
    url        = string
    credential = string # key in var.storage_credentials
    comment    = optional(string)
    read_only  = optional(bool, false)
    isolated   = optional(bool, true)
    grants     = optional(map(list(string)), {}) # e.g. { "data-engineers" = ["READ_FILES", "CREATE_EXTERNAL_VOLUME"] }
  }))
  default = {}
}

variable "volumes" {
  description = "UC volumes keyed by \"<catalog>.<schema>.<volume>\" (schema must exist in var.catalogs)."
  type = map(object({
    volume_type      = optional(string, "MANAGED") # MANAGED | EXTERNAL
    storage_location = optional(string)            # required for EXTERNAL, inside an external location
    comment          = optional(string)
    grants           = optional(map(list(string)), {}) # e.g. { "data-engineers" = ["READ_VOLUME", "WRITE_VOLUME"] }
  }))
  default = {}
}

############################################
# ABAC (attribute-based access control) policies
############################################

variable "abac_policies" {
  description = <<-EOT
    Tag-driven row filter / column mask policies. The UDF (function_name) must already exist in UC.
    policy_type: POLICY_TYPE_COLUMN_MASK | POLICY_TYPE_ROW_FILTER.
    match_condition selects the columns (e.g. "hasTagValue('pii', 'email')"); the matched column is passed to the function.
  EOT
  type = map(object({
    on_securable_type     = string # CATALOG | SCHEMA | TABLE
    on_securable_fullname = string
    policy_type           = string
    function_name         = string # catalog.schema.function
    to_principals         = list(string)
    except_principals     = optional(list(string), [])
    when_condition        = optional(string)
    match_condition       = string
    extra_constants       = optional(list(string), []) # extra constant args passed to the function
    comment               = optional(string)
  }))
  default = {}
}

############################################
# SQL warehouses
############################################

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

############################################
# Workspace entitlements
############################################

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

############################################
# Observability: system tables & notification destinations
############################################

variable "system_schemas" {
  description = "System schemas to enable, e.g. [\"access\", \"compute\", \"lakeflow\", \"query\", \"storage\"]. Some (e.g. billing) are always on."
  type        = list(string)
  default     = []
}

variable "notification_destinations" {
  description = "Notification destinations. type: EMAIL | SLACK | MICROSOFT_TEAMS | GENERIC_WEBHOOK. Webhook URLs go in var.notification_webhook_urls."
  type = map(object({
    type      = string
    addresses = optional(list(string), []) # EMAIL only
  }))
  default = {}
}

variable "notification_webhook_urls" {
  description = "Webhook URLs keyed by destination name. Ephemeral: never stored in plan or state (write-only args)."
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
