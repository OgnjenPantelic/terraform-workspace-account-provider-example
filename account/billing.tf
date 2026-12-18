# Budgets and serverless budget policies

locals {
  budget_workspace_ids = {
    for k, b in var.budgets : k => distinct(concat(b.workspace_ids, [for w in b.workspaces : var.workspaces[w].workspace_id]))
  }
  policy_workspace_ids = {
    for k, p in var.budget_policies : k => distinct(concat(p.workspace_ids, [for w in p.workspaces : var.workspaces[w].workspace_id]))
  }
}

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
      for_each = length(local.budget_workspace_ids[each.key]) > 0 ? [1] : []
      content {
        operator = "IN"
        values   = local.budget_workspace_ids[each.key]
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
  binding_workspace_ids = length(local.policy_workspace_ids[each.key]) > 0 ? local.policy_workspace_ids[each.key] : null
  custom_tags = [
    for k, v in each.value.custom_tags : {
      key   = k
      value = v
    }
  ]
}
