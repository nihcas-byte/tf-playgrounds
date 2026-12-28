# Linux Virtual Machine Module

Manages a **single** Azure Linux Virtual Machine (`azurerm_linux_virtual_machine.this`), its primary Network Interface (`azurerm_network_interface.this`), its OS disk (inline `os_disk` block), and an optional map of managed data disks (`azurerm_managed_disk.data` + `azurerm_virtual_machine_data_disk_attachment.data`). Callers instantiate multiple VMs with `for_each` at the module block.

## Brownfield Import Notes

- `lifecycle { ignore_changes = [admin_password] }` is enabled because Azure does not return `admin_password` on refresh.
- Existing VMs often have `source_image_reference` or `custom_data` quirks; see [docs/troubleshooting.md](../../docs/troubleshooting.md).
- Verify whether the VM uses `StandardSSD_LRS`, `Premium_LRS`, or `Standard_LRS` for `os_disk.storage_account_type`, and match `zone` exactly.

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
| [azurerm_linux_virtual_machine.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/linux_virtual_machine) | resource |
| [azurerm_managed_disk.data](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/managed_disk) | resource |
| [azurerm_network_interface.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_interface) | resource |
| [azurerm_virtual_machine_data_disk_attachment.data](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/virtual_machine_data_disk_attachment) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_data_disks"></a> [data\_disks](#input\_data\_disks) | Optional map of managed data disks to create and attach, keyed by a stable logical key. | `map(object(...))` | `{}` | no |
| <a name="input_location"></a> [location](#input\_location) | Azure region where the VM exists. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Name of the Linux Virtual Machine. | `string` | n/a | yes |
| <a name="input_nic"></a> [nic](#input\_nic) | Primary network interface configuration. | `object(...)` | n/a | yes |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Name of the resource group containing the VM, NIC, and data disks. | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags to apply to the VM, NIC, and managed data disks. | `map(string)` | `{}` | no |
| <a name="input_vm"></a> [vm](#input\_vm) | Linux Virtual Machine configuration object. | `object(...)` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_data_disk_ids"></a> [data\_disk\_ids](#output\_data\_disk\_ids) | Map of logical data disk key to managed disk resource ID. |
| <a name="output_id"></a> [id](#output\_id) | Azure resource ID of the Linux Virtual Machine. |
| <a name="output_name"></a> [name](#output\_name) | Name of the Linux Virtual Machine. |
| <a name="output_nic_id"></a> [nic\_id](#output\_nic\_id) | Azure resource ID of the primary Network Interface. |
| <a name="output_private_ip_address"></a> [private\_ip\_address](#output\_private\_ip\_address) | Private IP address assigned to the primary Network Interface. |
<!-- END_TF_DOCS -->
