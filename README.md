# tf_workspace_account

Terraform for configuring a Databricks account with several workspaces (dev, test, prod) and their Unity Catalog objects, run by a single platform team from one repo. All inputs come from per-root `env.tfvars` files; see the `env.tfvars.example` file in each root.

> **Disclaimer:** Please note that this Terraform template is provided as an example to help illustrate a possible implementation. It is not a production-ready solution or a substitute for reviewing your requirements. Please adapt and validate it for your environment, including security, access controls, networking, provider and module versions, and expected costs, before using it. You are responsible for testing the configuration and any changes made to it.

**Scope:** this repo configures existing workspaces. The Azure infrastructure (workspaces, VNets, access connectors, storage accounts) and the Entra ID groups are owned by IT and are only referenced here.

## Layout: one repo, one state per layer and environment

```
.
├── modules/
│   ├── workspace-config/      # compute policies, SQL warehouses, secrets, entitlements, notification destinations
│   └── catalog/               # catalogs, schemas, bindings, grants, storage credentials, external locations,
│                              # volumes, tag assignments, ABAC, data quality, data classification
├── account/                   # ONE state: budgets, budget policies, group -> workspace assignment,
│                              # metastore-wide system tables and governed tag policies
├── workspaces/{dev,test,prod} # ONE state per workspace  -> module "workspace-config"
├── catalogs/{dev,test,prod}   # ONE state per environment -> module "catalog"
├── backend.hcl.example        # shared remote state settings (each root sets its own key)
├── scripts/changed-roots.sh   # works out which roots a change affects (used by both pipelines)
├── scripts/run-tests.sh       # runs all offline tests (terraform test + script tests)
└── ci-examples/               # example pipelines, NOT active in this repo
    ├── github-actions/        # copy to .github/workflows/
    └── azure-devops/          # copy azure-pipelines.yml + pipelines/ to the repo root
```

**Why it's split this way**
- **Small blast radius.** A change to dev catalogs only plans and applies `catalogs/dev`. It can't touch prod, and a plan never has to cover the whole estate.
- **Change frequency.** Account settings change rarely, workspace configuration sometimes, catalogs and grants most often. Each lives in its own state.
- **Same code everywhere.** dev, test and prod call the same modules with different `env.tfvars`, so they stay identical by design.
- **Provider boundaries.** `account/` uses the account-level provider. `workspaces/` and `catalogs/` use a workspace-level provider for their environment.

**Apply order:** `account` → `workspaces/<env>` → `catalogs/<env>`. The pipelines enforce it.
- `account/` assigns groups to workspaces, which `workspaces/<env>` needs for entitlements. It also defines the governed tag policies that `catalogs/<env>` assigns.
- `catalogs/<env>` reads the notification destination IDs from the `workspaces/<env>` state (`terraform_remote_state`) instead of hard-coding them.

## Resources

| Area | Root / module | Purpose | Documentation | Resources | Provider |
|---|---|---|---|---|---|
| Budgets | `account/billing.tf` | Tracks spend and emails alerts when a monthly threshold is exceeded | [Budgets](https://learn.microsoft.com/en-us/azure/databricks/admin/account-settings/budgets) | `databricks_budget` | account |
| Budget policies (serverless tags) | `account/billing.tf` | Tags serverless usage automatically for cost attribution and chargeback | [Serverless usage policies](https://learn.microsoft.com/en-us/azure/databricks/admin/usage/budget-policies) | `databricks_budget_policy` | account |
| Workspace assignment of groups | `account/identity.tf` | Adds existing account-level groups to each workspace as users or admins | [Manage groups](https://learn.microsoft.com/en-us/azure/databricks/admin/users-groups/manage-groups) | `databricks_mws_permission_assignment`, `data.databricks_group` | account |
| System tables | `account/metastore.tf` | Enables system table schemas for audit, usage and lineage data (metastore-wide) | [System tables](https://learn.microsoft.com/en-us/azure/databricks/admin/system-tables/) | `databricks_system_schema` | workspace (metastore-wide) |
| Governed tag policies | `account/metastore.tf` | Defines allowed tag keys and values (account-wide) | [Governed tags](https://learn.microsoft.com/en-us/azure/databricks/admin/governed-tags/) | `databricks_tag_policy` | workspace (account-wide) |
| Compute policies | `modules/workspace-config` | Restricts cluster configuration and controls who can use each policy | [Compute policies](https://learn.microsoft.com/en-us/azure/databricks/admin/clusters/policies) | `databricks_cluster_policy`, `databricks_permissions` (CAN_USE) | workspace |
| SQL warehouses | `modules/workspace-config` | Creates SQL warehouses and controls who can use or manage them | [Create a SQL warehouse](https://learn.microsoft.com/en-us/azure/databricks/compute/sql-warehouse/create) | `databricks_sql_endpoint`, `databricks_permissions` | workspace |
| Secrets | `modules/workspace-config` | Creates secret scopes and secrets, and controls who can read or manage them | [Secret management](https://learn.microsoft.com/en-us/azure/databricks/security/secrets/) | `databricks_secret_scope`, `databricks_secret`, `databricks_secret_acl` | workspace |
| Entitlements | `modules/workspace-config` | Sets workspace access, SQL access and cluster creation rights per group | [Manage entitlements](https://learn.microsoft.com/en-us/azure/databricks/security/auth/entitlements) | `databricks_entitlements`, `data.databricks_group` | workspace |
| Notification destinations | `modules/workspace-config` | Creates reusable alert targets for jobs, SQL alerts and monitors | [Notification destinations](https://learn.microsoft.com/en-us/azure/databricks/admin/workspace-settings/notification-destinations) | `databricks_notification_destination` | workspace |
| Catalogs / schemas | `modules/catalog` | Creates catalogs and schemas | [Create catalogs](https://learn.microsoft.com/en-us/azure/databricks/catalogs/create-catalog) | `databricks_catalog`, `databricks_schema` | workspace |
| Catalog ↔ workspace binding | `modules/catalog` | Restricts isolated catalogs to specific workspaces (read-write or read-only) | [Workspace-catalog binding](https://learn.microsoft.com/en-us/azure/databricks/data-governance/unity-catalog/access-control/workspace-catalog-binding) | `databricks_workspace_binding` | workspace |
| UC permissions | `modules/catalog` | Grants privileges on catalogs, schemas, storage and volumes | [Manage privileges](https://learn.microsoft.com/en-us/azure/databricks/data-governance/unity-catalog/manage-privileges/) | `databricks_grants` | workspace |
| Storage credentials / external locations / volumes | `modules/catalog` | Connects UC to cloud storage and creates volumes for files | [Cloud storage](https://learn.microsoft.com/en-us/azure/databricks/connect/unity-catalog/cloud-storage/) · [Volumes](https://learn.microsoft.com/en-us/azure/databricks/volumes/) | `databricks_storage_credential`, `databricks_external_location`, `databricks_volume` | workspace |
| Governed tag assignments | `modules/catalog` | Assigns governed tags to UC objects | [Governed tags](https://learn.microsoft.com/en-us/azure/databricks/admin/governed-tags/) | `databricks_entity_tag_assignment` | workspace |
| ABAC row filters / column masks | `modules/catalog` | Applies tag-based row filters and column masks across tables | [ABAC](https://learn.microsoft.com/en-us/azure/databricks/data-governance/unity-catalog/abac/) | `databricks_policy_info` | workspace |
| Data Quality Monitoring | `modules/catalog` | Enables anomaly detection on schemas, with optional alerts | [Data quality monitoring](https://learn.microsoft.com/en-us/azure/databricks/data-governance/unity-catalog/data-quality-monitoring/) | `databricks_data_quality_monitor` | workspace |
| Data Classification | `modules/catalog` | Scans catalogs to detect and tag sensitive data (PII) | [Data Classification](https://learn.microsoft.com/en-us/azure/databricks/data-governance/unity-catalog/data-classification) | `databricks_data_classification_catalog_config` | workspace |

Written against `databricks/databricks` provider **~> 1.146**. Terraform resource reference: [registry.terraform.io/providers/databricks/databricks](https://registry.terraform.io/providers/databricks/databricks/latest/docs).

## Prerequisites

- Terraform >= 1.11 (write-only arguments keep webhook URLs out of state)
- Workspaces attached to a Unity Catalog metastore (created by IT)
- Account-level groups referenced in grants, ACLs and assignments (e.g. synced from Entra ID)
- An Azure Storage container for Terraform state, with versioning and soft delete enabled
- An identity (ideally an Entra ID service principal) that is:
  - **Account admin**, for budgets, budget policies and workspace assignment
  - **Workspace admin** and **metastore admin**, or holding the required UC privileges (`CREATE CATALOG`, `CREATE STORAGE CREDENTIAL`, `MANAGE`, and so on)
  - **Storage Blob Data Contributor** on the state container

## Setup

```bash
cp backend.hcl.example backend.hcl                  # state storage account / container
for d in account workspaces/* catalogs/*; do
  cp "$d/env.tfvars.example" "$d/env.tfvars"        # then edit the values
done
git add backend.hcl */env.tfvars */*/env.tfvars     # commit them: they hold no secrets
```

Secret values never go into `env.tfvars`. Pass them as environment variables (locally) or pipeline secrets (CI):

```bash
export TF_VAR_secrets='{"app-secrets/api-token":"<value>"}'
export TF_VAR_notification_webhook_urls='{"data-quality-teams":"https://..."}'
```

## Running locally

```bash
# CLI profiles, one per workspace plus one for the account
databricks auth login --host https://accounts.azuredatabricks.net --account-id <account-id>   # profile: ACCOUNT
databricks auth login --host https://adb-xxxx.azuredatabricks.net                             # profile: DEV, PROD, ...

cd workspaces/dev
terraform init -backend-config=../../backend.hcl
terraform plan -var-file=env.tfvars -var=workspace_profile=DEV
```

For `account/`, use `-backend-config=../backend.hcl -var=account_profile=ACCOUNT -var=metastore_workspace_profile=PROD`. In CI, leave the profiles unset; authentication comes from the environment.

## Tests

Everything below runs offline, without credentials, in a few seconds per root:

```bash
scripts/run-tests.sh
```

- **`terraform test` with mocked providers:**
  - `modules/*/tests`: module logic, such as isolation defaults, bindings, grants only where declared, volume handling, how alert destinations resolve, and the input validations.
  - `account/tests`: group assignment across workspaces, and resolving workspace keys to IDs in budgets.
  - `<root>/tests`: every `env.tfvars.example` converts to the module types and produces the expected objects.
- **`tests/changed-roots.test.sh`:** which roots CI plans and applies for a given change, including the ordering, de-duplication and fallback for a first push.

Both example pipelines run these on every PR and before any apply.

## CI/CD

> **Note:** The pipelines in `ci-examples/` are reference examples. They are not active in this repo and haven't been run in your environment. Copy the one you need into place (see below) and expect to adjust authentication, service connections and environment names for your setup.

Both pipelines follow the same flow:
- **Pull request:** `scripts/changed-roots.sh` works out which roots the change affects. Each one is formatted, validated and planned. On GitHub, the plan is posted as a PR comment.
  - Changing a root folder affects that root.
  - Changing `modules/<x>` affects every root using that module.
  - Changing the pipelines, scripts or `backend.hcl` affects all roots.
- **Merge to main:** apply in layer order (`account` → `workspaces` → `catalogs`), affected roots only. Dev and test apply straight away. **Prod and `account/` wait for an approval**, because `account/` affects every workspace.
- **Authentication:** Entra ID workload identity federation (OIDC), so no client secrets are stored. Terraform reuses the Azure CLI session for both the Databricks provider (`DATABRICKS_AUTH_TYPE=azure-cli`) and the state backend.

**GitHub Actions** (`ci-examples/github-actions/`)
1. Copy `terraform.yml` and `terraform-root.yml` to `.github/workflows/` in your repo.
2. Create an Entra ID app registration or service principal. Give it **federated credentials** for this repo with the subjects `repo:<org>/<repo>:environment:plan`, `...:environment:nonprod` and `...:environment:prod`.
3. Add repository variables `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`. Optionally add the secrets `TF_VAR_SECRETS` and `TF_VAR_NOTIFICATION_WEBHOOK_URLS` (JSON).
4. Create the environments `plan`, `nonprod` and `prod`, and add **required reviewers** on `prod`.

Until `AZURE_CLIENT_ID` is set, the workflow only runs the offline tests and skips plan and apply.

**Azure DevOps** (`ci-examples/azure-devops/`)
1. Copy `azure-pipelines.yml` and the `pipelines/` folder to the root of your repo, and create a pipeline from `azure-pipelines.yml`.
2. Create an Azure Resource Manager service connection named `databricks-terraform`, using **workload identity federation**.
3. Create the environments `nonprod` and `prod`, and add an **approval check** on `prod`.
4. Add a branch policy on `main` with build validation using this pipeline, so PRs get a plan.
5. Optionally add the secret variables `TF_VAR_SECRETS` and `TF_VAR_NOTIFICATION_WEBHOOK_URLS` (JSON).

Notes:
- The apply job re-plans after the approval and applies that plan. Reviewers approve based on the PR plan.
- Federated tokens are short-lived (about an hour). Very long applies may need splitting.

## Adding an environment or a catalog

- **New catalog:** add it to `catalogs/<env>/env.tfvars`. Only that environment is planned and applied.
- **New environment** (e.g. `uat`):
  1. Copy `workspaces/test` and `catalogs/test` to `uat`, and change the state `key` in `versions.tf` and `local.env` in `catalogs/uat/main.tf`.
  2. Add the workspace to `account/env.tfvars`.
  3. Add `uat` to `ENVS` in `scripts/changed-roots.sh`, and to the env lists in `azure-pipelines.yml` if you use Azure DevOps.

## Bringing existing objects under Terraform

Use `import` blocks in the relevant root, or the [Terraform exporter](https://registry.terraform.io/providers/databricks/databricks/latest/docs/guides/experimental-exporter) to generate code, so existing catalogs, grants and warehouses are adopted instead of recreated. Run a plan and check that it shows no unexpected destroys before the first apply.

## What doesn't belong here

Jobs, pipelines, notebooks and dashboards belong in **Databricks Asset Bundles** in the data project repos. This repo manages the platform (workspace configuration, Unity Catalog, permissions, policies, warehouses). Mixing the two leads to drift and noisy plans.

## When to move to several repos

- Other teams start owning parts of the platform, for example domain teams managing their own catalogs. They get their own repos that call these modules, pinned with git tags (`source = "git::https://...//modules/catalog?ref=v1.2.0"`).
- Compliance requires separating who can change prod from who can change non-prod, beyond environment approvals and branch protection.
- The repo becomes slow to review or plan.

## Notes and gotchas

- **`databricks_grants` is authoritative.** It revokes any privilege on that securable that is not declared here. Use `databricks_grant` (singular) instead if you need non-authoritative, additive grants.
- **Isolated catalogs** (`isolated = true`) are bound to the workspace of the provider that creates them, i.e. the environment's workspace. `extra_bindings` adds more workspaces, with `BINDING_TYPE_READ_WRITE` or `BINDING_TYPE_READ_ONLY` (e.g. dev reading prod).
- **Metastore-wide settings** (system schemas, tag policies) live only in `account/`, so they're declared once rather than once per environment.
- **Data Quality Monitor:** if no alert is configured, `notification_settings` is omitted, which deletes any alert configured in the UI. Manage alerts in one place only. Alerts accept workspace user IDs or Slack, Teams or webhook destinations; **email notification destinations are rejected by the API.** `alert_destinations` names are resolved from the `workspaces/<env>` state, so apply that root first.
- **Data Classification: known provider bug** ([#5985](https://github.com/databricks/terraform-provider-databricks/issues/5985)). On accounts with serverless usage policies enabled, create fails with `Usage policy ID must not be empty`. Until it's fixed, enable classification in the UI or leave `data_classification = {}`.
- **Budget policies** need `CreateBudgetPolicyPermission`, i.e. account admin or billing admin. Budgets and budget policies are Public Preview.
- **Compute policies:** use either `definition_json` or `policy_family_id`.
- **Secrets** are stored in Terraform state. Keep the state container access-controlled, or use Azure Key Vault–backed scopes.
- **Storage credentials** need an Azure Databricks Access Connector with access to the storage account (created by IT). Creating one requires metastore admin or `CREATE STORAGE CREDENTIAL`.
- **ABAC policies** reference UDFs that must already exist, and the caller needs `MANAGE` on the securable.
- **Notification destinations:** webhook URLs are write-only; increment `notification_webhook_version` to push a changed URL.
- **Entitlements** look up groups in the workspace, so the groups must be assigned in `account/` first.

## Ideas for extending this

- Workspace configuration (`databricks_workspace_conf`), IP access lists
- Serverless network policies and NCC (account level)
- Service principals and their OAuth secrets
- Lakehouse Federation connections (`databricks_connection`)
