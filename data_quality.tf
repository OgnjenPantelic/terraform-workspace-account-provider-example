# Data Quality Monitoring (schema anomaly detection) and Data Classification (workspace-level provider)

resource "databricks_data_quality_monitor" "schema" {
  for_each = var.schema_quality_monitors
  provider = databricks.workspace

  object_type = "schema"
  object_id   = databricks_schema.this[each.key].schema_id

  anomaly_detection_config = merge(
    length(each.value.excluded_table_full_names) > 0 ? {
      excluded_table_full_names = each.value.excluded_table_full_names
    } : {},
    # Omitting notification_settings removes any alert set up in the UI.
    length(each.value.alert_user_ids) + length(each.value.alert_destination_ids) + length(each.value.alert_destinations) > 0 ? {
      notification_settings = {
        on_unhealthy_table = {
          destination_user_ids = each.value.alert_user_ids
          destination_ids = concat(
            each.value.alert_destination_ids,
            [for d in each.value.alert_destinations : databricks_notification_destination.this[d].id]
          )
        }
      }
    } : {}
  )
}

resource "databricks_data_classification_catalog_config" "this" {
  for_each = var.data_classification
  provider = databricks.workspace

  parent = "catalogs/${databricks_catalog.this[each.key].name}"

  # included_schemas and excluded_schemas are mutually exclusive; neither = scan all schemas.
  included_schemas = length(each.value.included_schemas) > 0 ? { names = each.value.included_schemas } : null
  excluded_schemas = length(each.value.excluded_schemas) > 0 ? { names = each.value.excluded_schemas } : null

  auto_tag_configs = length(each.value.auto_tag_classes) > 0 ? [
    for c in each.value.auto_tag_classes : {
      classification_tag = c
      auto_tagging_mode  = "AUTO_TAGGING_ENABLED"
    }
  ] : null

  depends_on = [databricks_schema.this]
}
