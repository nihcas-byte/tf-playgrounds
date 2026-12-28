# Network Security Group Module

Manages a **single** Azure Network Security Group (`azurerm_network_security_group.this`) and its security rules as **separate** `azurerm_network_security_rule.rules` resources keyed by a stable logical key. Callers instantiate multiple NSGs with `for_each` at the module block.

Inline `security_rule` blocks are intentionally avoided so individual rules can be imported, reviewed, and changed without rewriting the entire NSG block (see [docs/troubleshooting.md](../../docs/troubleshooting.md)).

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
| [azurerm_network_security_group.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_group) | resource |
| [azurerm_network_security_rule.rules](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_rule) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_location"></a> [location](#input\_location) | Azure region where the Network Security Group exists. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Name of the Network Security Group. | `string` | n/a | yes |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Name of the resource group containing the Network Security Group. | `string` | n/a | yes |
| <a name="input_rules"></a> [rules](#input\_rules) | Map of NSG security rules keyed by a stable logical key. Created as standalone azurerm\_network\_security\_rule resources (never inline). | `map(object(...))` | `{}` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags to apply to the Network Security Group. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_id"></a> [id](#output\_id) | Azure resource ID of the Network Security Group. |
| <a name="output_name"></a> [name](#output\_name) | Name of the Network Security Group. |
| <a name="output_rule_ids"></a> [rule\_ids](#output\_rule\_ids) | Map of logical rule key to Azure resource ID of each Network Security Rule. |
<!-- END_TF_DOCS -->
