# Budgets and serverless budget policies (account-level provider)

resource "databricks_budget" "this" {
  for_each = var.budgets
  provider = databricks.account

  display_name = each.key

  alert_configurations {
    time_period        = "MONTH"
    trigger_type       = "CUMULATIVE_SPENDING_EXCEEDED"
    quantity_type      = "LIST_PRICE_DOLLARS_USD"
    quantity_threshold = tostring(each.value.monthly_threshold_usd)

    dynamic "action_configurations" {
      for_each = toset(each.value.alert_emails)
      content {
        action_type = "EMAIL_NOTIFICATION"
        target      = action_configurations.value
      }
    }
  }

  filter {
    dynamic "workspace_id" {
      for_each = length(each.value.workspace_ids) > 0 ? [1] : []
      content {
        operator = "IN"
        values   = each.value.workspace_ids
      }
    }

    dynamic "tags" {
      for_each = each.value.tags
      content {
        key = tags.key
        value {
          operator = "IN"
          values   = tags.value
        }
      }
    }
  }
}

resource "databricks_budget_policy" "this" {
  for_each = var.budget_policies
  provider = databricks.account

  policy_name           = each.key
  binding_workspace_ids = length(each.value.workspace_ids) > 0 ? each.value.workspace_ids : null
  custom_tags = [
    for k, v in each.value.custom_tags : {
      key   = k
      value = v
    }
  ]
}
