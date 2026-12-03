# Secret scopes, secrets and secret ACLs (workspace-level provider)

locals {
  secret_acls = merge([
    for scope, cfg in var.secret_scopes : {
      for principal, permission in cfg.acls :
      "${scope}|${principal}" => {
        scope      = scope
        principal  = principal
        permission = permission
      }
    }
  ]...)
}

resource "databricks_secret_scope" "this" {
  for_each = var.secret_scopes
  provider = databricks.workspace

  name = each.key
}

resource "databricks_secret" "this" {
  # Keys are "<scope>/<key>"; values stay out of plan output because the variable is sensitive.
  for_each = nonsensitive(toset(keys(var.secrets)))
  provider = databricks.workspace

  scope        = databricks_secret_scope.this[split("/", each.key)[0]].name
  key          = split("/", each.key)[1]
  string_value = var.secrets[each.key]
}

resource "databricks_secret_acl" "this" {
  for_each = local.secret_acls
  provider = databricks.workspace

  scope      = databricks_secret_scope.this[each.value.scope].name
  principal  = each.value.principal
  permission = each.value.permission
}
