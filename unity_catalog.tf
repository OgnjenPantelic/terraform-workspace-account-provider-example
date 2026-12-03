# Catalogs, schemas, catalog-workspace bindings and grants (workspace-level provider)

locals {
  schemas = merge([
    for cat_name, cat in var.catalogs : {
      for schema_name, schema in cat.schemas :
      "${cat_name}.${schema_name}" => merge(schema, {
        catalog = cat_name
        name    = schema_name
      })
    }
  ]...)

  catalog_extra_bindings = merge([
    for cat_name, cat in var.catalogs : {
      for ws_id, binding_type in cat.extra_bindings :
      "${cat_name}|${ws_id}" => {
        catalog      = cat_name
        workspace_id = ws_id
        binding_type = binding_type
      }
    }
  ]...)
}

resource "databricks_catalog" "this" {
  for_each = var.catalogs
  provider = databricks.workspace

  name         = each.key
  comment      = each.value.comment
  storage_root = each.value.storage_root
  properties   = each.value.properties

  # ISOLATED = only bound workspaces can access the catalog.
  # When set by Terraform, the catalog is automatically bound to this workspace.
  isolation_mode = each.value.isolated ? "ISOLATED" : "OPEN"
}

resource "databricks_schema" "this" {
  for_each = local.schemas
  provider = databricks.workspace

  catalog_name = databricks_catalog.this[each.value.catalog].name
  name         = each.value.name
  comment      = each.value.comment
}

# Bind isolated catalogs to additional workspaces (e.g. a read-only binding for a reporting workspace)
resource "databricks_workspace_binding" "catalog" {
  for_each = local.catalog_extra_bindings
  provider = databricks.workspace

  securable_type = "catalog"
  securable_name = databricks_catalog.this[each.value.catalog].name
  workspace_id   = each.value.workspace_id
  binding_type   = each.value.binding_type
}

# NOTE: databricks_grants is authoritative for the securable: any grant not listed here is revoked.
resource "databricks_grants" "catalog" {
  for_each = { for k, v in var.catalogs : k => v if length(v.grants) > 0 }
  provider = databricks.workspace

  catalog = databricks_catalog.this[each.key].name

  dynamic "grant" {
    for_each = each.value.grants
    content {
      principal  = grant.key
      privileges = grant.value
    }
  }
}

resource "databricks_grants" "schema" {
  for_each = { for k, v in local.schemas : k => v if length(v.grants) > 0 }
  provider = databricks.workspace

  schema = databricks_schema.this[each.key].id

  dynamic "grant" {
    for_each = each.value.grants
    content {
      principal  = grant.key
      privileges = grant.value
    }
  }
}
