# Workspace configuration for this environment (same module for dev, test and prod)

module "workspace" {
  source = "../../modules/workspace-config"

  cluster_policies             = var.cluster_policies
  sql_warehouses               = var.sql_warehouses
  secret_scopes                = var.secret_scopes
  secrets                      = var.secrets
  group_entitlements           = var.group_entitlements
  notification_destinations    = var.notification_destinations
  notification_webhook_urls    = var.notification_webhook_urls
  notification_webhook_version = var.notification_webhook_version
}
