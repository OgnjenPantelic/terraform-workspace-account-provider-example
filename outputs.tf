# Outputs: IDs and names of created resources (budgets, catalogs, schemas, warehouses, volumes, etc.)

output "budget_ids" {
  value = { for k, v in databricks_budget.this : k => v.budget_configuration_id }
}

output "budget_policy_ids" {
  value = { for k, v in databricks_budget_policy.this : k => v.policy_id }
}

output "catalogs" {
  value = [for c in databricks_catalog.this : c.name]
}

output "schema_ids" {
  value = { for k, s in databricks_schema.this : k => s.schema_id }
}

output "cluster_policy_ids" {
  value = { for k, p in databricks_cluster_policy.this : k => p.id }
}

output "secret_scopes" {
  value = [for s in databricks_secret_scope.this : s.name]
}

output "sql_warehouse_ids" {
  value = { for k, w in databricks_sql_endpoint.this : k => w.id }
}

output "volume_paths" {
  value = { for k, v in databricks_volume.this : k => v.volume_path }
}

output "notification_destination_ids" {
  value = { for k, d in databricks_notification_destination.this : k => d.id }
}
