# Two providers:
#   - databricks.account   -> account console APIs (budgets, budget policies, workspace assignment)
#   - databricks.metastore -> workspace API of one workspace, used only for metastore-wide settings
# Authentication comes from CLI profiles (local) or the environment (CI/CD), see README.

provider "databricks" {
  alias      = "account"
  host       = var.account_host
  account_id = var.account_id
  profile    = var.account_profile
}

provider "databricks" {
  alias   = "metastore"
  host    = var.metastore_workspace_host
  profile = var.metastore_workspace_profile
}
