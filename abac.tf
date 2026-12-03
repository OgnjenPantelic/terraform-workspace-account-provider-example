# Attribute-based access control (ABAC): tag-driven row filters and column masks (workspace-level provider)
#
# The masking / filter UDFs must already exist in Unity Catalog, e.g.:
#   CREATE FUNCTION prod.governance.mask_email(email STRING) RETURN '***@***';
# The caller needs MANAGE on the securable the policy is defined on.

resource "databricks_policy_info" "this" {
  for_each = var.abac_policies
  provider = databricks.workspace

  name                  = each.key
  comment               = each.value.comment
  policy_type           = each.value.policy_type
  on_securable_type     = each.value.on_securable_type
  on_securable_fullname = each.value.on_securable_fullname
  for_securable_type    = "TABLE"
  to_principals         = each.value.to_principals
  except_principals     = length(each.value.except_principals) > 0 ? each.value.except_principals : null
  when_condition        = each.value.when_condition

  match_columns = [
    {
      condition = each.value.match_condition
      alias     = "matched_col"
    }
  ]

  column_mask = each.value.policy_type == "POLICY_TYPE_COLUMN_MASK" ? {
    function_name = each.value.function_name
    on_column     = "matched_col"
    using         = length(each.value.extra_constants) > 0 ? [for c in each.value.extra_constants : { constant = c }] : null
  } : null

  row_filter = each.value.policy_type == "POLICY_TYPE_ROW_FILTER" ? {
    function_name = each.value.function_name
    using = concat(
      [{ alias = "matched_col", constant = null }],
      [for c in each.value.extra_constants : { alias = null, constant = c }]
    )
  } : null

  depends_on = [
    databricks_tag_policy.this,
    databricks_catalog.this,
    databricks_schema.this,
  ]
}
