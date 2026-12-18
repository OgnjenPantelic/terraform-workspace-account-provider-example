# Workspace entitlements per group
# Groups must already be assigned to the workspace. That happens in the account/ root
# (account/identity.tf), so apply account/ before workspaces/<env>.

data "databricks_group" "workspace" {
  for_each = var.group_entitlements

  display_name = each.key
}

resource "databricks_entitlements" "group" {
  for_each = var.group_entitlements

  group_id                   = data.databricks_group.workspace[each.key].id
  workspace_access           = each.value.workspace_access
  databricks_sql_access      = each.value.databricks_sql_access
  allow_cluster_create       = each.value.allow_cluster_create
  allow_instance_pool_create = each.value.allow_instance_pool_create
}
