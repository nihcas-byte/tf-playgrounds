# Stack: `stacks/prod/compute`

State key: `compute.tfstate`.

Holds IaaS compute workloads — primarily Linux Virtual Machines, their primary NICs, and attached managed data disks — managed through `modules/linux-virtual-machine`.

## Import Order

1. `azurerm_resource_group.compute`
2. `module.linux_virtual_machine["<key>"].azurerm_network_interface.this`
3. `module.linux_virtual_machine["<key>"].azurerm_linux_virtual_machine.this`
4. `module.linux_virtual_machine["<key>"].azurerm_managed_disk.data["<disk_key>"]`
5. `module.linux_virtual_machine["<key>"].azurerm_virtual_machine_data_disk_attachment.data["<disk_key>"]`

> **Skip platform-managed VMSS instances:** NICs and disks owned by AKS (`MC_*`) or Virtual Machine Scale Set instances are auto-skipped by `scripts/gen-tiering.py`.

## Typical Terraform Resource Types

- `azurerm_resource_group`
- `azurerm_network_interface`
- `azurerm_linux_virtual_machine`
- `azurerm_windows_virtual_machine` (deferred until a dedicated module is added)
- `azurerm_managed_disk`
- `azurerm_virtual_machine_data_disk_attachment`
- `azurerm_virtual_machine_extension`
- `azurerm_availability_set`

## Import-ID Notes

| Resource Type | Format / Registry Reference |
| --- | --- |
| `azurerm_network_interface` | `/subscriptions/<subscription-id>/resourceGroups/<rg-name>/providers/Microsoft.Network/networkInterfaces/<nic-name>` — [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_interface#import) |
| `azurerm_linux_virtual_machine` | `/subscriptions/<subscription-id>/resourceGroups/<rg-name>/providers/Microsoft.Compute/virtualMachines/<vm-name>` — [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/linux_virtual_machine#import) |
| `azurerm_managed_disk` | `/subscriptions/<subscription-id>/resourceGroups/<rg-name>/providers/Microsoft.Compute/disks/<disk-name>` — [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/managed_disk#import) |
| `azurerm_virtual_machine_data_disk_attachment` | Composite ID (`<vm-id>/dataDisks/<disk-name>`); verify exact syntax on [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/virtual_machine_data_disk_attachment#import) before importing. |

## Common `ignore_changes` Cases

- **`admin_password`:** Already configured in `modules/linux-virtual-machine/main.tf` because Azure never returns passwords on read.
- **`custom_data`:** Add if existing VMs were created with cloud-init scripts that are not stored in this repository.
- **`source_image_reference`:** Only if `version = "latest"` was originally specified and you want to avoid drift when Canonical publishes newer builds (prefer pinning the actual deployed version).
- **VM extensions (`azurerm_virtual_machine_extension`):** Watch for Azure Monitor / Defender auto-deployed extensions that cause noise on refresh.
