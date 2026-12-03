# Storage credentials, external locations and volumes, with grants (workspace-level provider)

resource "databricks_storage_credential" "this" {
  for_each = var.storage_credentials
  provider = databricks.workspace

  name           = each.key
  comment        = each.value.comment
  read_only      = each.value.read_only
  isolation_mode = each.value.isolated ? "ISOLATION_MODE_ISOLATED" : "ISOLATION_MODE_OPEN"

  dynamic "azure_managed_identity" {
    for_each = each.value.access_connector_id != null ? [1] : []
    content {
      access_connector_id = each.value.access_connector_id
      managed_identity_id = each.value.managed_identity_id
    }
  }

  dynamic "aws_iam_role" {
    for_each = each.value.aws_role_arn != null ? [1] : []
    content {
      role_arn = each.value.aws_role_arn
    }
  }
}

resource "databricks_external_location" "this" {
  for_each = var.external_locations
  provider = databricks.workspace

  name            = each.key
  url             = each.value.url
  credential_name = databricks_storage_credential.this[each.value.credential].name
  comment         = each.value.comment
  read_only       = each.value.read_only
  isolation_mode  = each.value.isolated ? "ISOLATION_MODE_ISOLATED" : "ISOLATION_MODE_OPEN"
}

resource "databricks_volume" "this" {
  for_each = var.volumes
  provider = databricks.workspace

  catalog_name     = split(".", each.key)[0]
  schema_name      = databricks_schema.this["${split(".", each.key)[0]}.${split(".", each.key)[1]}"].name
  name             = split(".", each.key)[2]
  volume_type      = each.value.volume_type
  storage_location = each.value.volume_type == "EXTERNAL" ? each.value.storage_location : null
  comment          = each.value.comment

  depends_on = [databricks_external_location.this]
}

# databricks_grants is authoritative per securable (see README).
resource "databricks_grants" "storage_credential" {
  for_each = { for k, v in var.storage_credentials : k => v if length(v.grants) > 0 }
  provider = databricks.workspace

  storage_credential = databricks_storage_credential.this[each.key].name

  dynamic "grant" {
    for_each = each.value.grants
    content {
      principal  = grant.key
      privileges = grant.value
    }
  }
}

resource "databricks_grants" "external_location" {
  for_each = { for k, v in var.external_locations : k => v if length(v.grants) > 0 }
  provider = databricks.workspace

  external_location = databricks_external_location.this[each.key].name

  dynamic "grant" {
    for_each = each.value.grants
    content {
      principal  = grant.key
      privileges = grant.value
    }
  }
}

resource "databricks_grants" "volume" {
  for_each = { for k, v in var.volumes : k => v if length(v.grants) > 0 }
  provider = databricks.workspace

  volume = databricks_volume.this[each.key].id

  dynamic "grant" {
    for_each = each.value.grants
    content {
      principal  = grant.key
      privileges = grant.value
    }
  }
}
