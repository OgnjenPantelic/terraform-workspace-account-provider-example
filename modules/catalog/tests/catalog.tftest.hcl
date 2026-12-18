# Unit tests for modules/catalog. Run offline with a mocked provider:
#   cd modules/catalog && terraform init && terraform test

mock_provider "databricks" {}

variables {
  catalogs = {
    "dev_sales" = {
      comment = "Sales"
      grants  = { "data-engineers" = ["USE_CATALOG", "SELECT"] }
      extra_bindings = {
        "2222222222222222" = "BINDING_TYPE_READ_ONLY"
      }
      schemas = {
        "bronze" = {}
        "gold"   = { grants = { "bi-users" = ["USE_SCHEMA", "SELECT"] } }
      }
    }
    "dev_finance" = {
      isolated = false
      schemas  = { "silver" = {} }
    }
  }
}

run "catalogs_schemas_and_bindings" {
  command = plan

  assert {
    condition     = length(databricks_catalog.this) == 2
    error_message = "Expected 2 catalogs."
  }

  assert {
    condition     = toset(keys(databricks_schema.this)) == toset(["dev_sales.bronze", "dev_sales.gold", "dev_finance.silver"])
    error_message = "Schemas should be keyed <catalog>.<schema>."
  }

  assert {
    condition     = databricks_catalog.this["dev_sales"].isolation_mode == "ISOLATED"
    error_message = "Catalogs are isolated by default."
  }

  assert {
    condition     = databricks_catalog.this["dev_finance"].isolation_mode == "OPEN"
    error_message = "isolated = false should give an OPEN catalog."
  }

  assert {
    condition     = keys(databricks_workspace_binding.catalog) == ["dev_sales|2222222222222222"]
    error_message = "Only the extra binding should be created."
  }

  assert {
    condition     = databricks_workspace_binding.catalog["dev_sales|2222222222222222"].binding_type == "BINDING_TYPE_READ_ONLY"
    error_message = "Binding type should be passed through."
  }

  assert {
    condition     = keys(databricks_grants.catalog) == ["dev_sales"] && keys(databricks_grants.schema) == ["dev_sales.gold"]
    error_message = "Grants should only exist where grants are declared."
  }
}

run "storage_and_volumes" {
  command = plan

  variables {
    storage_credentials = {
      "cred" = { access_connector_id = "/subscriptions/x/resourceGroups/rg/providers/Microsoft.Databricks/accessConnectors/ac" }
    }
    external_locations = {
      "loc" = { url = "abfss://c@sa.dfs.core.windows.net/", credential = "cred", read_only = true }
    }
    volumes = {
      "dev_sales.bronze.landing" = { volume_type = "EXTERNAL", storage_location = "abfss://c@sa.dfs.core.windows.net/landing" }
      "dev_sales.gold.exports"   = { storage_location = "abfss://ignored" } # MANAGED: location must be dropped
    }
  }

  assert {
    condition     = databricks_storage_credential.this["cred"].isolation_mode == "ISOLATION_MODE_ISOLATED"
    error_message = "Storage credentials are isolated by default."
  }

  assert {
    condition     = databricks_external_location.this["loc"].read_only == true
    error_message = "read_only should be passed to the external location."
  }

  assert {
    condition     = databricks_volume.this["dev_sales.bronze.landing"].storage_location == "abfss://c@sa.dfs.core.windows.net/landing"
    error_message = "External volumes keep their storage location."
  }

  assert {
    condition     = databricks_volume.this["dev_sales.gold.exports"].storage_location == null
    error_message = "Managed volumes must not get a storage location."
  }

  assert {
    condition     = databricks_volume.this["dev_sales.gold.exports"].schema_name == "gold" && databricks_volume.this["dev_sales.gold.exports"].name == "exports"
    error_message = "Volume key should split into catalog.schema.volume."
  }
}

run "tags_and_abac" {
  command = plan

  variables {
    entity_tag_assignments = [
      { entity_type = "catalogs", entity_name = "dev_sales", tag_key = "environment", tag_value = "dev" },
    ]
    abac_policies = {
      "mask" = {
        on_securable_type     = "CATALOG"
        on_securable_fullname = "dev_sales"
        policy_type           = "POLICY_TYPE_COLUMN_MASK"
        function_name         = "dev_sales.gold.mask"
        to_principals         = ["account users"]
        match_condition       = "hasTag('pii')"
      }
    }
  }

  assert {
    condition     = keys(databricks_entity_tag_assignment.this) == ["catalogs|dev_sales|environment"]
    error_message = "Tag assignments should be keyed type|name|key."
  }

  assert {
    condition     = databricks_policy_info.this["mask"].column_mask.function_name == "dev_sales.gold.mask" && databricks_policy_info.this["mask"].row_filter == null
    error_message = "A column mask policy should set column_mask only."
  }
}

run "alert_destination_resolved_from_ids" {
  # apply against the mock provider so schema IDs are known
  command = apply

  variables {
    notification_destination_ids = { "dq-teams" = "dest-123" }
    schema_quality_monitors = {
      "dev_sales.gold" = { alert_destinations = ["dq-teams"], alert_destination_ids = ["dest-999"] }
    }
  }

  assert {
    condition = (
      databricks_data_quality_monitor.schema["dev_sales.gold"].anomaly_detection_config.notification_settings.on_unhealthy_table.destination_ids
      == tolist(["dest-999", "dest-123"])
    )
    error_message = "Destination names should resolve to IDs and be appended to explicit IDs."
  }

  assert {
    condition     = databricks_data_quality_monitor.schema["dev_sales.gold"].object_id == databricks_schema.this["dev_sales.gold"].schema_id
    error_message = "The monitor should point at the schema."
  }
}

run "monitor_without_alerts_has_no_notification_settings" {
  command = apply

  variables {
    schema_quality_monitors = { "dev_sales.bronze" = {} }
  }

  assert {
    condition     = try(databricks_data_quality_monitor.schema["dev_sales.bronze"].anomaly_detection_config.notification_settings, null) == null
    error_message = "notification_settings should be omitted when no alert is configured."
  }
}

run "unknown_alert_destination_is_rejected" {
  command = plan

  variables {
    schema_quality_monitors = {
      "dev_sales.gold" = { alert_destinations = ["does-not-exist"] }
    }
  }

  expect_failures = [var.schema_quality_monitors]
}
