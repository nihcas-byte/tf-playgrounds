# Linux Web App Module

Manages a **single** Azure Linux Web App (`azurerm_linux_web_app.this`). Callers instantiate multiple web apps with `for_each` at the module block.

## Security & Brownfield Defaults

- **Secure defaults:** `https_only = true`, `ftps_state = "Disabled"`, `minimum_tls_version = "1.2"`, `http2_enabled = true`, `client_affinity_enabled = false`.
- **No secrets in outputs:** `site_credential` and publishing profiles are never exported.
- **App settings:** Supplied as a `map(string)` via `var.app_settings`. Prefer `@Microsoft.KeyVault(...)` references for secrets instead of plaintext values.
- **Zero-diff brownfield imports:** Pass live values explicitly for legacy apps that still allow HTTP, FTPS, or older TLS until remediated in a follow-up PR. See [docs/ASSUMPTIONS.md](../../docs/ASSUMPTIONS.md).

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
| [azurerm_linux_web_app.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/linux_web_app) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_app_settings"></a> [app\_settings](#input\_app\_settings) | Map of non-secret App Service application settings. | `map(string)` | `{}` | no |
| <a name="input_config"></a> [config](#input\_config) | Top-level Linux Web App configuration. | `object(...)` | `{}` | no |
| <a name="input_location"></a> [location](#input\_location) | Azure region where the Linux Web App exists. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Globally unique name of the Linux Web App. | `string` | n/a | yes |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Name of the resource group containing the Linux Web App. | `string` | n/a | yes |
| <a name="input_service_plan_id"></a> [service\_plan\_id](#input\_service\_plan\_id) | Resource ID of the App Service Plan hosting this Linux Web App. | `string` | n/a | yes |
| <a name="input_site_config"></a> [site\_config](#input\_site\_config) | Linux Web App site\_config object. | `object(...)` | `{}` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags to apply to the Linux Web App. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_default_hostname"></a> [default\_hostname](#output\_default\_hostname) | Default azurewebsites.net hostname of the Linux Web App. |
| <a name="output_id"></a> [id](#output\_id) | Azure resource ID of the Linux Web App. |
| <a name="output_name"></a> [name](#output\_name) | Name of the Linux Web App. |
| <a name="output_outbound_ip_address_list"></a> [outbound\_ip\_address\_list](#output\_outbound\_ip\_address\_list) | List of outbound IP addresses for the Linux Web App. |
<!-- END_TF_DOCS -->
