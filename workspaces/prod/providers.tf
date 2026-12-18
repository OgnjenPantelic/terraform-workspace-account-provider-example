# Workspace-level provider for this environment.
# Authentication comes from a CLI profile (local) or the environment (CI/CD), see README.

provider "databricks" {
  host    = var.workspace_host
  profile = var.workspace_profile
}
