# tf_workspace_account

Terraform automation for Databricks account and workspace configuration. All inputs come from variables; see `terraform.tfvars.example`.

> **Disclaimer:** Please note that this Terraform template is provided as an example to help illustrate a possible implementation. It is not a production-ready solution or a substitute for reviewing your requirements. Please adapt and validate it for your environment, including security, access controls, networking, provider and module versions, and expected costs, before using it. You are responsible for testing the configuration and any changes made to it.

| Area | File | Resources | Provider |
|---|---|---|---|
| Budgets | `billing.tf` | `databricks_budget` | account |
| Budget policies (serverless tags) | `billing.tf` | `databricks_budget_policy` | account |
| Workspace assignment of groups | `identity.tf` | `databricks_mws_permission_assignment`, `data.databricks_group` | account |
| Catalogs / schemas | `unity_catalog.tf` | `databricks_catalog`, `databricks_schema` | workspace |
| Catalog ↔ workspace binding | `unity_catalog.tf` | `databricks_workspace_binding` | workspace |
| UC permissions | `unity_catalog.tf` | `databricks_grants` (catalog, schema) | workspace |
| Data Quality Monitoring | `data_quality.tf` | `databricks_data_quality_monitor` (schema anomaly detection) | workspace |
| Data Classification | `data_quality.tf` | `databricks_data_classification_catalog_config` | workspace |
| Governed tags | `tags.tf` | `databricks_tag_policy`, `databricks_entity_tag_assignment` | workspace |
| Secrets | `secrets.tf` | `databricks_secret_scope`, `databricks_secret`, `databricks_secret_acl` | workspace |
| Compute policies | `compute.tf` | `databricks_cluster_policy`, `databricks_permissions` (CAN_USE) | workspace |
| Storage credentials / external locations / volumes | `storage.tf` | `databricks_storage_credential`, `databricks_external_location`, `databricks_volume`, `databricks_grants` | workspace |
| ABAC row filters / column masks | `abac.tf` | `databricks_policy_info` | workspace |
| SQL warehouses | `warehouses.tf` | `databricks_sql_endpoint`, `databricks_permissions` (CAN_USE / CAN_MANAGE) | workspace |
| Entitlements | `entitlements.tf` | `databricks_entitlements`, `data.databricks_group` | workspace |
| System tables | `observability.tf` | `databricks_system_schema` | workspace (metastore-wide) |
| Notification destinations | `observability.tf` | `databricks_notification_destination` (email, Slack, Teams, webhook) | workspace |

Written against `databricks/databricks` provider **~> 1.146**.

## Prerequisites

- Terraform >= 1.11 (write-only arguments keep webhook URLs out of state)
- An identity (ideally a service principal) that is:
  - **Account admin**, for budgets, budget policies and workspace assignment
  - **Workspace admin** and **metastore admin**, or holding the required UC privileges (`CREATE CATALOG`, `MANAGE`, and so on)
- The workspace attached to a Unity Catalog metastore
- The groups referenced in grants, ACLs and assignments already existing at account level

## Authentication

Credentials are not hard-coded. Use one of these:

```bash
# Option A: Databricks CLI profiles
databricks auth login --host https://accounts.azuredatabricks.net --account-id <account-id>   # profile: ACCOUNT
databricks auth login --host https://adb-xxxx.azuredatabricks.net                             # profile: WORKSPACE
# then set account_profile / workspace_profile in terraform.tfvars

# Option B: service principal via env vars (CI/CD)
export DATABRICKS_CLIENT_ID=...
export DATABRICKS_CLIENT_SECRET=...
```

## Usage

```bash
cp terraform.tfvars.example terraform.tfvars   # edit values
export TF_VAR_secrets='{"app-secrets/api-token":"<value>"}'   # keep secret values out of files
terraform init
terraform plan
terraform apply
```

## Notes and gotchas

- **`databricks_grants` is authoritative.** It revokes any privilege on that catalog or schema that is not declared here. Use `databricks_grant` (singular) instead if you need non-authoritative, additive grants.
- **Isolated catalogs** (`isolated = true`) are bound to the workspace that creates them automatically. `extra_bindings` adds more workspaces, with `BINDING_TYPE_READ_WRITE` or `BINDING_TYPE_READ_ONLY`.
- **Data Quality Monitor:** if `alert_user_ids` and `alert_destination_ids` are both empty, `notification_settings` is omitted, which deletes any alert configured in the UI. Manage alerts in one place only.
- **Data Quality Monitor alerts** accept workspace user IDs (`alert_user_ids`) or Slack, Teams or webhook destinations. **Email notification destinations are rejected by the API.**
- **Data Classification: known provider bug** ([#5985](https://github.com/databricks/terraform-provider-databricks/issues/5985)). On accounts with serverless usage policies enabled, create fails with `Usage policy ID must not be empty`, because the resource has no `usage_policy_id` field yet. Until it's fixed, enable classification in the UI or leave `data_classification = {}`.
- **Budget policies** need `CreateBudgetPolicyPermission`, i.e. account admin or billing admin.
- **Data Classification:** set either `included_schemas` or `excluded_schemas`, not both. If neither is set, all current and future schemas are scanned. `auto_tag_classes` is Public Preview.
- **Budgets and budget policies** are Public Preview and need the account-level provider.
- **Tag policies** must exist before governed tags are assigned. `tags.tf` handles this with `depends_on`.
- **Compute policies:** use either `definition_json` or `policy_family_id`, for example `personal-vm`, `job-cluster` or `shared-compute`.
- **Secrets** are stored in Terraform state. Use a remote backend that is encrypted and access-controlled, or use Azure Key Vault–backed scopes.

- **Storage credentials** need an Azure Databricks Access Connector (or an AWS IAM role) with access to the storage account. Creating one requires metastore admin or `CREATE STORAGE CREDENTIAL`.
- **ABAC policies** reference UDFs that must already exist, and the caller needs `MANAGE` on the securable. The matched column is passed to the function as its first argument.
- **System schemas** are enabled metastore-wide, for every workspace on the metastore. Some, like `billing`, are always on and should not be declared.
- **Notification destinations:** pass webhook URLs through `TF_VAR_notification_webhook_urls`. They are write-only, so increment `notification_webhook_version` to push a changed URL. The data quality monitor can reference destinations by name with `alert_destinations`.
- **Entitlements** look up groups in the workspace, so the groups must already be assigned. In the same apply, `depends_on` covers the assignment made in `identity.tf`.

## Ideas for extending this

Other resources that fit this setup:
- Workspace configuration (`databricks_workspace_conf`)
- IP access lists
- Serverless network policies and NCC (account level)
- Service principals and their OAuth secrets
- Lakehouse Federation connections (`databricks_connection`)
