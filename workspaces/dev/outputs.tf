# Outputs. catalogs/<env> reads notification_destination_ids from this state.

output "cluster_policy_ids" {
  value = module.workspace.cluster_policy_ids
}

output "sql_warehouse_ids" {
  value = module.workspace.sql_warehouse_ids
}

output "secret_scopes" {
  value = module.workspace.secret_scopes
}

output "notification_destination_ids" {
  value = module.workspace.notification_destination_ids
}
