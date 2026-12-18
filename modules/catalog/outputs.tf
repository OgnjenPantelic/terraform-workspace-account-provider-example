# Outputs: names and IDs of created Unity Catalog objects

output "catalogs" {
  value = [for c in databricks_catalog.this : c.name]
}

output "schema_ids" {
  value = { for k, s in databricks_schema.this : k => s.schema_id }
}

output "external_locations" {
  value = { for k, l in databricks_external_location.this : k => l.url }
}

output "volume_paths" {
  value = { for k, v in databricks_volume.this : k => v.volume_path }
}
