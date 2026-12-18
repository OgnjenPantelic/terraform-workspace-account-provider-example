# Tests for the account/ root. Run offline with mocked providers:
#   cd account && terraform init -backend=false && terraform test -var-file=env.tfvars.example

mock_provider "databricks" {
  alias = "account"
  mock_data "databricks_group" {
    defaults = {
      id = "123"
    }
  }
}

mock_provider "databricks" {
  alias = "metastore"
}

run "example_values" {
  command = plan

  assert {
    condition     = length(databricks_mws_permission_assignment.groups) == 9
    error_message = "Expected one assignment per workspace/group pair in env.tfvars.example (3 + 2 + 4)."
  }

  assert {
    condition     = databricks_mws_permission_assignment.groups["prod|platform-admins"].workspace_id == 3333333333333333
    error_message = "Assignments should target the workspace of their env key."
  }

  assert {
    condition     = length(data.databricks_group.account) == 4
    error_message = "Each group should be looked up once, not once per workspace."
  }

  assert {
    condition     = toset(local.budget_workspace_ids["non-prod-monthly"]) == toset([1111111111111111, 2222222222222222])
    error_message = "Budget workspace keys should resolve to workspace IDs."
  }

  assert {
    condition     = toset(databricks_budget_policy.this["data-science-serverless"].binding_workspace_ids) == toset([1111111111111111, 3333333333333333])
    error_message = "Budget policy workspace keys should resolve to workspace IDs."
  }

  assert {
    condition     = length(databricks_system_schema.this) == 4 && length(databricks_tag_policy.this) == 2
    error_message = "Metastore-wide resources should be created once."
  }
}

run "ids_and_keys_are_merged_without_duplicates" {
  command = plan

  variables {
    budgets = {
      "b" = { monthly_threshold_usd = 1, alert_emails = ["a@example.com"], workspaces = ["dev"], workspace_ids = [1111111111111111, 42] }
    }
    budget_policies = {
      "any" = { custom_tags = { team = "x" } }
    }
  }

  assert {
    condition     = local.budget_workspace_ids["b"] == tolist([1111111111111111, 42])
    error_message = "IDs and keys should be merged and de-duplicated."
  }

  assert {
    condition     = databricks_budget_policy.this["any"].binding_workspace_ids == null
    error_message = "No workspaces means the policy is usable everywhere (null binding)."
  }
}

run "unknown_workspace_key_fails" {
  command = plan

  variables {
    budgets = {
      "b" = { monthly_threshold_usd = 1, alert_emails = ["a@example.com"], workspaces = ["uat"] }
    }
  }

  expect_failures = [var.budgets]
}

run "unknown_workspace_key_in_budget_policy_fails" {
  command = plan

  variables {
    budget_policies = {
      "p" = { custom_tags = { team = "x" }, workspaces = ["uat"] }
    }
  }

  expect_failures = [var.budget_policies]
}
