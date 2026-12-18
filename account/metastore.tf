# Metastore-wide settings that affect every workspace: system tables and governed tag policies.
# These use the workspace-level API, so they go through var.metastore_workspace_host
# (any workspace attached to the metastore, typically prod).

# NOTE: enabling a system schema applies to every workspace on the metastore.
resource "databricks_system_schema" "this" {
  for_each = toset(var.system_schemas)
  provider = databricks.metastore

  schema = each.value
}

# Governed tags are account-wide: define the allowed keys/values once, assign them per catalog in catalogs/<env>.
resource "databricks_tag_policy" "this" {
  for_each = var.tag_policies
  provider = databricks.metastore

  tag_key     = each.key
  description = each.value.description
  values      = length(each.value.values) > 0 ? [for v in each.value.values : { name = v }] : null
}
