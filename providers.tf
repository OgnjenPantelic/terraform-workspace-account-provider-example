# Two providers:
#   - databricks.account   -> account console APIs (budgets, budget policies, workspace assignment)
#   - databricks.workspace -> workspace + Unity Catalog APIs (everything else)
#
# Authentication is NOT hard-coded. Use one of:
#   - Databricks CLI profiles (`databricks auth login`), referenced via *_profile variables
#   - Environment variables (DATABRICKS_CLIENT_ID / DATABRICKS_CLIENT_SECRET for a service principal,
#     ARM_* for Azure service principals, etc.)

provider "databricks" {
  alias      = "account"
  host       = var.account_host
  account_id = var.account_id
  profile    = var.account_profile
}

provider "databricks" {
  alias   = "workspace"
  host    = var.workspace_host
  profile = var.workspace_profile
}
