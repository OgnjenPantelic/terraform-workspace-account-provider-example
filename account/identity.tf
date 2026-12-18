# Assign existing account-level groups (synced from Entra ID by IT) to each workspace

locals {
  group_assignments = merge([
    for ws_key, ws in var.workspaces : {
      for group, a in ws.group_assignments :
      "${ws_key}|${group}" => {
        workspace_id = ws.workspace_id
        group        = group
        permissions  = a.permissions
      }
    }
  ]...)
}

data "databricks_group" "account" {
  for_each = toset([for a in local.group_assignments : a.group])
  provider = databricks.account

  display_name = each.key
}

resource "databricks_mws_permission_assignment" "groups" {
  for_each = local.group_assignments
  provider = databricks.account

  workspace_id = each.value.workspace_id
  principal_id = data.databricks_group.account[each.value.group].id
  permissions  = each.value.permissions
}
