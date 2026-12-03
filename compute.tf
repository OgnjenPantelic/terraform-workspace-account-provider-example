# Compute (cluster) policies and who can use them (workspace-level provider)

resource "databricks_cluster_policy" "this" {
  for_each = var.cluster_policies
  provider = databricks.workspace

  name                  = each.key
  description           = each.value.description
  definition            = each.value.definition_json
  policy_family_id      = each.value.policy_family_id
  max_clusters_per_user = each.value.max_clusters_per_user
}

resource "databricks_permissions" "cluster_policy" {
  for_each = { for k, v in var.cluster_policies : k => v if length(v.can_use_groups) > 0 }
  provider = databricks.workspace

  cluster_policy_id = databricks_cluster_policy.this[each.key].id

  dynamic "access_control" {
    for_each = toset(each.value.can_use_groups)
    content {
      group_name       = access_control.value
      permission_level = "CAN_USE"
    }
  }
}
