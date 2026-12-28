# Storage Account Module

Manages a **single** Azure Storage Account (`azurerm_storage_account.this`) and optional blob containers (`azurerm_storage_container.containers`). Callers instantiate multiple accounts with `for_each` at the module block.

## Security & Brownfield Defaults

- **Secure defaults:** `min_tls_version = "TLS1_2"`, `https_traffic_only_enabled = true`, `shared_access_key_enabled = false`, `allow_nested_items_to_be_public = false`, `default_to_oauth_authentication = true`, `cross_tenant_replication_enabled = false`.
- **No secrets in outputs:** Access keys and connection strings are never exported.
- **Zero-diff brownfield imports:** If an existing Storage Account still has `shared_access_key_enabled = true` or `allow_nested_items_to_be_public = true`, pass the live value explicitly in `var.config` during import so the plan stays at zero diff, then harden it in a separate PR. See [docs/ASSUMPTIONS.md](../../docs/ASSUMPTIONS.md).
- **azurerm 4.x note:** Containers use `storage_account_id` instead of deprecated `storage_account_name`. For existing containers imported with `storage_account_name`, see [docs/troubleshooting.md](../../docs/troubleshooting.md).

## Example Usage

See [`examples/basic/`](./examples/basic/).

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9, < 2.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | ~> 4.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | ~> 4.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_storage_account.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_account) | resource |
| [azurerm_storage_container.containers](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_container) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_config"></a> [config](#input\_config) | Storage Account configuration object with secure defaults. | `object(...)` | `{}` | no |
| <a name="input_containers"></a> [containers](#input\_containers) | Optional map of private blob containers keyed by a stable logical key. | `map(object(...))` | `{}` | no |
| <a name="input_location"></a> [location](#input\_location) | Azure region where the Storage Account exists. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Globally unique name of the Storage Account (3-24 lowercase alphanumeric characters). | `string` | n/a | yes |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Name of the resource group containing the Storage Account. | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags to apply to the Storage Account. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_container_ids"></a> [container\_ids](#output\_container\_ids) | Map of logical container key to Azure resource manager ID. |
| <a name="output_id"></a> [id](#output\_id) | Azure resource ID of the Storage Account. |
| <a name="output_name"></a> [name](#output\_name) | Name of the Storage Account. |
| <a name="output_primary_blob_endpoint"></a> [primary\_blob\_endpoint](#output\_primary\_blob\_endpoint) | Primary Blob service endpoint URL. |
| <a name="output_primary_blob_host"></a> [primary\_blob\_host](#output\_primary\_blob\_host) | Primary Blob service hostname. |
<!-- END_TF_DOCS -->
