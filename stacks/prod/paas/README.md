# Stack: `stacks/prod/paas`

State key: `paas.tfstate`.

Holds PaaS resources: the shared Linux App Service Plan (`azurerm_service_plan.shared`), Linux Web Apps (`module.linux_web_app`), and application Storage Accounts (`module.storage_account`).

## Import Order

1. `azurerm_resource_group.paas`
2. `azurerm_service_plan.shared`
3. `module.storage_account["<key>"]` (Storage Accounts before containers)
4. `module.linux_web_app["<key>"]` (Web Apps after their App Service Plan)

## Typical Terraform Resource Types

- `azurerm_resource_group`
- `azurerm_service_plan`
- `azurerm_linux_web_app`
- `azurerm_linux_web_app_slot`
- `azurerm_linux_function_app`
- `azurerm_storage_account`
- `azurerm_storage_container`
- `azurerm_postgresql_flexible_server`
- `azurerm_mssql_server` / `azurerm_mssql_database`

## Import-ID Notes

| Resource Type | Format / Registry Reference |
| --- | --- |
| `azurerm_service_plan` | `/subscriptions/<subscription-id>/resourceGroups/<rg-name>/providers/Microsoft.Web/serverFarms/<asp-name>` — [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/service_plan#import) |
| `azurerm_linux_web_app` | `/subscriptions/<subscription-id>/resourceGroups/<rg-name>/providers/Microsoft.Web/sites/<app-name>` — [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/linux_web_app#import) |
| `azurerm_storage_account` | `/subscriptions/<subscription-id>/resourceGroups/<rg-name>/providers/Microsoft.Storage/storageAccounts/<name>` — [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_account#import) |
| `azurerm_storage_container` | In `azurerm` 4.x with `storage_account_id`, verify the import ID format on [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_container#import). |

## Common `ignore_changes` Cases

- **`app_settings["WEBSITE_RUN_FROM_PACKAGE"]` or deployment-managed settings:** If app CI/CD updates `WEBSITE_RUN_FROM_PACKAGE` or `DOCKER_CUSTOM_IMAGE_NAME` outside Terraform, add targeted `ignore_changes` for those specific keys (or `site_config[0].application_stack[0].docker_image_name`) instead of ignoring all `app_settings`.
- **`sticky_settings` / `virtual_network_subnet_id`:** Check App Service deployment slot swap behavior before changing.
- **Hidden Azure tags (`hidden-link:*`):** App Service and Application Insights inject `hidden-link:*` tags that show up in diffs if omitted. Document and match them explicitly or ignore only those keys.
