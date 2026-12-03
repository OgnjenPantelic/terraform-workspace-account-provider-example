# Governed tag policies and tag assignments on Unity Catalog entities (workspace-level provider)

resource "databricks_tag_policy" "this" {
  for_each = var.tag_policies
  provider = databricks.workspace

  tag_key     = each.key
  description = each.value.description
  values      = length(each.value.values) > 0 ? [for v in each.value.values : { name = v }] : null
}

resource "databricks_entity_tag_assignment" "this" {
  for_each = {
    for a in var.entity_tag_assignments : "${a.entity_type}|${a.entity_name}|${a.tag_key}" => a
  }
  provider = databricks.workspace

  entity_type = each.value.entity_type
  entity_name = each.value.entity_name
  tag_key     = each.value.tag_key
  tag_value   = each.value.tag_value

  # Governed tags must exist before they are assigned; entities are created in unity_catalog.tf.
  depends_on = [
    databricks_tag_policy.this,
    databricks_catalog.this,
    databricks_schema.this,
  ]
}
