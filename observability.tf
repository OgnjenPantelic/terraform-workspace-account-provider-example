# System tables and notification destinations (workspace-level provider)

# NOTE: enabling system schemas is metastore-wide (affects every workspace on the metastore).
resource "databricks_system_schema" "this" {
  for_each = toset(var.system_schemas)
  provider = databricks.workspace

  schema = each.value
}

resource "databricks_notification_destination" "this" {
  for_each = var.notification_destinations
  provider = databricks.workspace

  display_name = each.key

  # Webhook URLs are write-only: never stored in plan or state.
  config_wo_version = each.value.type == "EMAIL" ? null : var.notification_webhook_version

  config {
    dynamic "email" {
      for_each = each.value.type == "EMAIL" ? [1] : []
      content {
        addresses = each.value.addresses
      }
    }

    dynamic "slack" {
      for_each = each.value.type == "SLACK" ? [1] : []
      content {
        url_wo = var.notification_webhook_urls[each.key]
      }
    }

    dynamic "microsoft_teams" {
      for_each = each.value.type == "MICROSOFT_TEAMS" ? [1] : []
      content {
        url_wo = var.notification_webhook_urls[each.key]
      }
    }

    dynamic "generic_webhook" {
      for_each = each.value.type == "GENERIC_WEBHOOK" ? [1] : []
      content {
        url_wo = var.notification_webhook_urls[each.key]
      }
    }
  }
}
