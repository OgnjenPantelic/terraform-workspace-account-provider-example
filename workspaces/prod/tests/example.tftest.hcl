# Checks that env.tfvars.example is valid for this root. Offline, mocked provider:
#   terraform init -backend=false && terraform test -var-file=env.tfvars.example

mock_provider "databricks" {
  mock_data "databricks_group" {
    defaults = {
      id = "1"
    }
  }
}

variables {
  secrets                   = { "app-secrets/api-token" = "dummy" }
  notification_webhook_urls = { "data-quality-teams" = "https://example.webhook.office.com/x" }
}

run "example_values_plan" {
  command = apply

  assert {
    condition     = length(module.workspace.sql_warehouse_ids) == 1 && contains(keys(module.workspace.sql_warehouse_ids), "prod-serverless")
    error_message = "Expected the prod warehouse."
  }

  assert {
    condition     = toset(keys(output.notification_destination_ids)) == toset(["platform-email", "data-quality-teams"])
    error_message = "Notification destination IDs must be exported for catalogs/prod."
  }
}
