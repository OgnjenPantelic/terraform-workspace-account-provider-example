# SQL warehouses and who can use / manage them (workspace-level provider)

resource "databricks_sql_endpoint" "this" {
  for_each = var.sql_warehouses
  provider = databricks.workspace

  name                      = each.key
  cluster_size              = each.value.cluster_size
  warehouse_type            = "PRO" # required for serverless
  enable_serverless_compute = each.value.serverless
  min_num_clusters          = each.value.min_num_clusters
  max_num_clusters          = each.value.max_num_clusters
  auto_stop_mins            = each.value.auto_stop_mins

  dynamic "tags" {
    for_each = length(each.value.tags) > 0 ? [1] : []
    content {
      dynamic "custom_tags" {
        for_each = each.value.tags
        content {
          key   = custom_tags.key
          value = custom_tags.value
        }
      }
    }
  }
}

resource "databricks_permissions" "sql_warehouse" {
  for_each = {
    for k, v in var.sql_warehouses : k => v
    if length(v.can_use_groups) + length(v.can_manage_groups) > 0
  }
  provider = databricks.workspace

  sql_endpoint_id = databricks_sql_endpoint.this[each.key].id

  dynamic "access_control" {
    for_each = toset(each.value.can_use_groups)
    content {
      group_name       = access_control.value
      permission_level = "CAN_USE"
    }
  }

  dynamic "access_control" {
    for_each = toset(each.value.can_manage_groups)
    content {
      group_name       = access_control.value
      permission_level = "CAN_MANAGE"
    }
  }
}
