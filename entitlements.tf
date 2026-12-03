# Workspace entitlements per group (workspace-level provider)
# Groups must already be assigned to the workspace (see identity.tf / var.workspace_group_assignments).

data "databricks_group" "workspace" {
  for_each = var.group_entitlements
  provider = databricks.workspace

  display_name = each.key

  depends_on = [databricks_mws_permission_assignment.groups]
}

resource "databricks_entitlements" "group" {
  for_each = var.group_entitlements
  provider = databricks.workspace

  group_id                   = data.databricks_group.workspace[each.key].id
  workspace_access           = each.value.workspace_access
  databricks_sql_access      = each.value.databricks_sql_access
  allow_cluster_create       = each.value.allow_cluster_create
  allow_instance_pool_create = each.value.allow_instance_pool_create
}
