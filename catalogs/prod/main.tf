# Unity Catalog objects for this environment (same module for dev, test and prod)

locals {
  env = "prod"
}

# Read outputs of workspaces/prod (e.g. notification destination IDs) instead of hard-coding them.
data "terraform_remote_state" "workspace" {
  count   = var.state_backend == null ? 0 : 1
  backend = "azurerm"

  config = merge(var.state_backend, {
    key              = "workspaces/${local.env}.tfstate"
    use_azuread_auth = true
  })
}

module "catalog" {
  source = "../../modules/catalog"

  catalogs                = var.catalogs
  storage_credentials     = var.storage_credentials
  external_locations      = var.external_locations
  volumes                 = var.volumes
  entity_tag_assignments  = var.entity_tag_assignments
  abac_policies           = var.abac_policies
  schema_quality_monitors = var.schema_quality_monitors
  data_classification     = var.data_classification

  notification_destination_ids = merge(
    try(data.terraform_remote_state.workspace[0].outputs.notification_destination_ids, {}),
    var.notification_destination_ids,
  )
}
