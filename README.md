# tf_workspace_account

Terraform automation for Databricks account and workspace configuration. All inputs come from variables; see `terraform.tfvars.example`.

> **Disclaimer:** Please note that this Terraform template is provided as an example to help illustrate a possible implementation. It is not a production-ready solution or a substitute for reviewing your requirements. Please adapt and validate it for your environment, including security, access controls, networking, provider and module versions, and expected costs, before using it. You are responsible for testing the configuration and any changes made to it.

| Area | File | Purpose | Documentation | Resources | Provider |
|---|---|---|---|---|---|
| Budgets | `billing.tf` | Tracks spend and emails alerts when a monthly threshold is exceeded | [Budgets](https://learn.microsoft.com/en-us/azure/databricks/admin/account-settings/budgets) | `databricks_budget` | account |
| Budget policies (serverless tags) | `billing.tf` | Tags serverless usage automatically for cost attribution and chargeback | [Serverless usage policies](https://learn.microsoft.com/en-us/azure/databricks/admin/usage/budget-policies) | `databricks_budget_policy` | account |
| Workspace assignment of groups | `identity.tf` | Adds existing account-level groups to the workspace as users or admins | [Manage groups](https://learn.microsoft.com/en-us/azure/databricks/admin/users-groups/manage-groups) | `databricks_mws_permission_assignment`, `data.databricks_group` | account |
| Catalogs / schemas | `unity_catalog.tf` | Creates catalogs and schemas | [Create catalogs](https://learn.microsoft.com/en-us/azure/databricks/catalogs/create-catalog) | `databricks_catalog`, `databricks_schema` | workspace |
| Catalog ↔ workspace binding | `unity_catalog.tf` | Restricts isolated catalogs to specific workspaces (read-write or read-only) | [Workspace-catalog binding](https://learn.microsoft.com/en-us/azure/databricks/data-governance/unity-catalog/access-control/workspace-catalog-binding) | `databricks_workspace_binding` | workspace |
| UC permissions | `unity_catalog.tf` | Grants privileges on catalogs and schemas | [Manage privileges](https://learn.microsoft.com/en-us/azure/databricks/data-governance/unity-catalog/manage-privileges/) | `databricks_grants` (catalog, schema) | workspace |
| Data Quality Monitoring | `data_quality.tf` | Enables anomaly detection on schemas, with optional alerts | [Data quality monitoring](https://learn.microsoft.com/en-us/azure/databricks/data-governance/unity-catalog/data-quality-monitoring/) | `databricks_data_quality_monitor` (schema anomaly detection) | workspace |
| Data Classification | `data_quality.tf` | Scans catalogs to detect and tag sensitive data (PII) | [Data Classification](https://learn.microsoft.com/en-us/azure/databricks/data-governance/unity-catalog/data-classification) | `databricks_data_classification_catalog_config` | workspace |
| Governed tags | `tags.tf` | Defines allowed tag keys and values and assigns tags to UC objects | [Governed tags](https://learn.microsoft.com/en-us/azure/databricks/admin/governed-tags/) | `databricks_tag_policy`, `databricks_entity_tag_assignment` | workspace |
| Secrets | `secrets.tf` | Creates secret scopes and secrets, and controls who can read or manage them | [Secret management](https://learn.microsoft.com/en-us/azure/databricks/security/secrets/) | `databricks_secret_scope`, `databricks_secret`, `databricks_secret_acl` | workspace |
| Compute policies | `compute.tf` | Restricts cluster configuration and controls who can use each policy | [Compute policies](https://learn.microsoft.com/en-us/azure/databricks/admin/clusters/policies) | `databricks_cluster_policy`, `databricks_permissions` (CAN_USE) | workspace |
| Storage credentials / external locations / volumes | `storage.tf` | Connects UC to cloud storage and creates volumes for files, with grants | [Cloud storage](https://learn.microsoft.com/en-us/azure/databricks/connect/unity-catalog/cloud-storage/) · [Volumes](https://learn.microsoft.com/en-us/azure/databricks/volumes/) | `databricks_storage_credential`, `databricks_external_location`, `databricks_volume`, `databricks_grants` | workspace |
| ABAC row filters / column masks | `abac.tf` | Applies tag-based row filters and column masks across tables | [ABAC](https://learn.microsoft.com/en-us/azure/databricks/data-governance/unity-catalog/abac/) | `databricks_policy_info` | workspace |
| SQL warehouses | `warehouses.tf` | Creates SQL warehouses and controls who can use or manage them | [Create a SQL warehouse](https://learn.microsoft.com/en-us/azure/databricks/compute/sql-warehouse/create) | `databricks_sql_endpoint`, `databricks_permissions` (CAN_USE / CAN_MANAGE) | workspace |
| Entitlements | `entitlements.tf` | Sets workspace access, SQL access and cluster creation rights per group | [Manage entitlements](https://learn.microsoft.com/en-us/azure/databricks/security/auth/entitlements) | `databricks_entitlements`, `data.databricks_group` | workspace |
| System tables | `observability.tf` | Enables system table schemas for audit, usage and lineage data | [System tables](https://learn.microsoft.com/en-us/azure/databricks/admin/system-tables/) | `databricks_system_schema` | workspace (metastore-wide) |
| Notification destinations | `observability.tf` | Creates reusable alert targets for jobs, SQL alerts and monitors | [Notification destinations](https://learn.microsoft.com/en-us/azure/databricks/admin/workspace-settings/notification-destinations) | `databricks_notification_destination` (email, Slack, Teams, webhook) | workspace |

Written against `databricks/databricks` provider **~> 1.146**. Documentation links point to the Azure Databricks docs; AWS and GCP equivalents are at [docs.databricks.com](https://docs.databricks.com). Terraform resource reference: [registry.terraform.io/providers/databricks/databricks](https://registry.terraform.io/providers/databricks/databricks/latest/docs).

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
