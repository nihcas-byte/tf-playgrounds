# Stack: `stacks/prod/shared`

State key: `shared.tfstate`.

Holds foundational, low-churn platform singletons referenced by downstream stacks: shared resource group, central Log Analytics workspace, platform Key Vault, and shared Storage Accounts (diagnostics, logs, archives).

## Import Order

1. `azurerm_resource_group.shared`
2. `azurerm_log_analytics_workspace.central`
3. `azurerm_key_vault.platform` (verify `rbac_authorization_enabled` matches the live vault; legacy vaults often use access policies instead of RBAC!)
4. `module.storage_account["<key>"]` (Storage Accounts first, then any containers)
5. Role assignments (`azurerm_role_assignment`) if adopted into this stack

## Typical Terraform Resource Types

- `azurerm_resource_group`
- `azurerm_log_analytics_workspace`
- `azurerm_key_vault`
- `azurerm_storage_account`
- `azurerm_storage_container`
- `azurerm_role_assignment`
- `azurerm_monitor_diagnostic_setting`

## Import-ID Notes

| Resource Type | Format / Registry Reference |
| --- | --- |
| `azurerm_resource_group` | `/subscriptions/<subscription-id>/resourceGroups/<rg-name>` — [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/resource_group#import) |
| `azurerm_log_analytics_workspace` | `/subscriptions/<subscription-id>/resourceGroups/<rg-name>/providers/Microsoft.OperationalInsights/workspaces/<name>` — [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/log_analytics_workspace#import) |
| `azurerm_key_vault` | `/subscriptions/<subscription-id>/resourceGroups/<rg-name>/providers/Microsoft.KeyVault/vaults/<name>` — [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/key_vault#import) |
| `azurerm_storage_account` | `/subscriptions/<subscription-id>/resourceGroups/<rg-name>/providers/Microsoft.Storage/storageAccounts/<name>` — [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_account#import) |
| `azurerm_storage_container` | In `azurerm` 4.x with `storage_account_id`, verify the exact ARM vs data-plane import ID format on the [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_container#import) before importing. |

## Common `ignore_changes` Cases

- **`azurerm_key_vault.access_policy`:** Only if you manage access policies as standalone `azurerm_key_vault_access_policy` resources or have legacy vaults not yet migrated to RBAC.
- **`tags`:** Only for specific keys automatically injected by Azure Policy (never ignore the entire `tags` map without documenting why in `docs/ASSUMPTIONS.md`).
- **Key Vault secrets / certificates:** Do **not** import secret values into Terraform state unless explicitly approved.
