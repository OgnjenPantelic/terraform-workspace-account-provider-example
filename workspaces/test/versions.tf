# Terraform / provider versions and remote state (one state for the test workspace)

terraform {
  required_version = ">= 1.11.0"

  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = "~> 1.146"
    }
  }

  # Storage account / container come from ../../backend.hcl: terraform init -backend-config=../../backend.hcl
  backend "azurerm" {
    key              = "workspaces/test.tfstate"
    use_azuread_auth = true
  }
}
