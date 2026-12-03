# Assign existing account-level groups to the workspace (account-level provider)

data "databricks_group" "account" {
  for_each = var.workspace_group_assignments
  provider = databricks.account

  display_name = each.key
}

resource "databricks_mws_permission_assignment" "groups" {
  for_each = var.workspace_group_assignments
  provider = databricks.account

  workspace_id = var.workspace_id
  principal_id = data.databricks_group.account[each.key].id
  permissions  = each.value.permissions
}
