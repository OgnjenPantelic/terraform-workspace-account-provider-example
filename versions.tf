# Terraform and Databricks provider version requirements (and optional remote backend)

terraform {
  required_version = ">= 1.11.0" # write-only args for webhook URLs

  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = "~> 1.146"
    }
  }

  # Configure a remote backend for real use, e.g. azurerm / s3 / gcs.
  # backend "azurerm" {}
}
