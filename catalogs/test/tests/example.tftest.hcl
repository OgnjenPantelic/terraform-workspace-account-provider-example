# Checks that env.tfvars.example is valid for this root. Offline, mocked provider:
#   terraform init -backend=false && terraform test -var-file=env.tfvars.example

mock_provider "databricks" {}

variables {
  state_backend                = null # no remote state in tests
  notification_destination_ids = { "data-quality-teams" = "dest-1" }
}

run "example_values_plan" {
  command = apply

  assert {
    condition     = toset(output.catalogs) == toset(["test_sales", "test_finance"])
    error_message = "Expected the test catalogs."
  }

  assert {
    condition     = length(output.schema_ids) == 6
    error_message = "Expected bronze/silver/gold in both catalogs."
  }

  assert {
    condition     = alltrue([for k in keys(output.schema_ids) : startswith(k, "test_")])
    error_message = "Every schema should belong to a test catalog."
  }
}
