# Unit tests for modules/workspace-config. Run offline with a mocked provider:
#   cd modules/workspace-config && terraform init && terraform test

mock_provider "databricks" {
  mock_data "databricks_group" {
    defaults = {
      id = "group-id-1"
    }
  }
}

run "policies_warehouses_secrets_entitlements" {
  command = plan

  variables {
    cluster_policies = {
      "small"    = { definition_json = "{}", can_use_groups = ["data-engineers", "analysts"] }
      "personal" = { policy_family_id = "personal-vm" }
    }
    sql_warehouses = {
      "wh"       = { can_use_groups = ["analysts"], can_manage_groups = ["platform-admins"], tags = { team = "bi" } }
      "wh-quiet" = {}
    }
    secret_scopes = {
      "app" = { acls = { "data-engineers" = "READ", "platform-admins" = "MANAGE" } }
    }
    secrets = { "app/token" = "s3cr3t" }
    group_entitlements = {
      "analysts" = { allow_cluster_create = false }
    }
  }

  assert {
    condition     = keys(databricks_permissions.cluster_policy) == ["small"]
    error_message = "Policies without groups should get no permissions resource."
  }

  assert {
    condition     = length(databricks_permissions.cluster_policy["small"].access_control) == 2
    error_message = "One CAN_USE entry per group."
  }

  assert {
    condition     = keys(databricks_permissions.sql_warehouse) == ["wh"]
    error_message = "Warehouses without groups should get no permissions resource."
  }

  assert {
    condition     = toset([for a in databricks_permissions.sql_warehouse["wh"].access_control : a.permission_level]) == toset(["CAN_USE", "CAN_MANAGE"])
    error_message = "Warehouse should get CAN_USE and CAN_MANAGE entries."
  }

  assert {
    condition     = databricks_sql_endpoint.this["wh"].warehouse_type == "PRO" && databricks_sql_endpoint.this["wh"].enable_serverless_compute == true
    error_message = "Serverless warehouses must be PRO."
  }

  assert {
    condition     = toset(keys(databricks_secret_acl.this)) == toset(["app|data-engineers", "app|platform-admins"])
    error_message = "One ACL per scope/principal."
  }

  assert {
    condition     = databricks_secret.this["app/token"].scope == "app" && databricks_secret.this["app/token"].key == "token"
    error_message = "Secret key should split into scope/key."
  }

  assert {
    condition     = databricks_entitlements.group["analysts"].group_id == "group-id-1" && databricks_entitlements.group["analysts"].workspace_access == true
    error_message = "Entitlements should use the looked-up group and the defaults."
  }
}

run "webhook_destination_with_url" {
  command = plan

  variables {
    notification_destinations = {
      "email" = { type = "EMAIL", addresses = ["a@example.com"] }
      "teams" = { type = "MICROSOFT_TEAMS" }
    }
    notification_webhook_urls = { "teams" = "https://example.webhook.office.com/x" }
  }

  assert {
    condition     = databricks_notification_destination.this["email"].config_wo_version == null
    error_message = "Email destinations don't use write-only versioning."
  }

  assert {
    condition     = databricks_notification_destination.this["teams"].config_wo_version == 1
    error_message = "Webhook destinations should carry the write-only version."
  }
}

run "webhook_destination_without_url_is_rejected" {
  command = plan

  variables {
    notification_destinations = { "slack" = { type = "SLACK" } }
  }

  expect_failures = [var.notification_destinations]
}
