# Outputs: IDs of created workspace objects. catalogs/<env> reads notification_destination_ids via remote state.

output "cluster_policy_ids" {
  value = { for k, p in databricks_cluster_policy.this : k => p.id }
}

output "sql_warehouse_ids" {
  value = { for k, w in databricks_sql_endpoint.this : k => w.id }
}

output "secret_scopes" {
  value = [for s in databricks_secret_scope.this : s.name]
}

output "notification_destination_ids" {
  value = { for k, d in databricks_notification_destination.this : k => d.id }
}
