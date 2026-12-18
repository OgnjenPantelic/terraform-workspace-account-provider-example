# Outputs: account-level IDs

output "workspace_ids" {
  value = { for k, ws in var.workspaces : k => ws.workspace_id }
}

output "budget_ids" {
  value = { for k, v in databricks_budget.this : k => v.budget_configuration_id }
}

output "budget_policy_ids" {
  value = { for k, v in databricks_budget_policy.this : k => v.policy_id }
}
