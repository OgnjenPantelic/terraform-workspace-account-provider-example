# Governed tag assignments on Unity Catalog entities.
# The tag policies themselves are account-wide and live in account/metastore.tf,
# so apply account/ before catalogs/<env>.

resource "databricks_entity_tag_assignment" "this" {
  for_each = {
    for a in var.entity_tag_assignments : "${a.entity_type}|${a.entity_name}|${a.tag_key}" => a
  }

  entity_type = each.value.entity_type
  entity_name = each.value.entity_name
  tag_key     = each.value.tag_key
  tag_value   = each.value.tag_value

  # Entities are created in unity_catalog.tf.
  depends_on = [
    databricks_catalog.this,
    databricks_schema.this,
  ]
}
