# Outputs

output "catalogs" {
  value = module.catalog.catalogs
}

output "schema_ids" {
  value = module.catalog.schema_ids
}

output "external_locations" {
  value = module.catalog.external_locations
}

output "volume_paths" {
  value = module.catalog.volume_paths
}
