# Provider requirements. The caller passes a workspace-level databricks provider.

terraform {
  required_version = ">= 1.11.0" # write-only args for webhook URLs

  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = "~> 1.146"
    }
  }
}
