# Notification destinations: reusable alert targets for jobs, SQL alerts and data quality monitors

resource "databricks_notification_destination" "this" {
  for_each = var.notification_destinations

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
