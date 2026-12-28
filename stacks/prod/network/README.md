# Stack: `stacks/prod/network`

State key: `network.tfstate`.

Holds hub networking singletons (`azurerm_virtual_network.hub`, `azurerm_public_ip.firewall`, `azurerm_firewall.hub`), hub subnets (`azurerm_subnet.hub`), and repeated Network Security Groups managed through `modules/nsg`.

## Import Order

1. `azurerm_resource_group.network`
2. `azurerm_virtual_network.hub` (never use inline `subnet {}` blocks alongside standalone `azurerm_subnet`)
3. `azurerm_subnet.hub["<key>"]` (especially `AzureFirewallSubnet` before the firewall)
4. `module.nsg["<key>"].azurerm_network_security_group.this` (never inline `security_rule {}` blocks)
5. `module.nsg["<key>"].azurerm_network_security_rule.rules["<rule_key>"]`
6. `azurerm_subnet_network_security_group_association.hub["<key>"]`
7. `azurerm_public_ip.firewall`
8. `azurerm_firewall.hub`

## Typical Terraform Resource Types

- `azurerm_resource_group`
- `azurerm_virtual_network`
- `azurerm_subnet`
- `azurerm_network_security_group`
- `azurerm_network_security_rule`
- `azurerm_subnet_network_security_group_association`
- `azurerm_route_table`
- `azurerm_route`
- `azurerm_public_ip`
- `azurerm_firewall`
- `azurerm_firewall_policy`
- `azurerm_virtual_network_peering`

## Import-ID Notes

| Resource Type | Format / Registry Reference |
| --- | --- |
| `azurerm_virtual_network` | `/subscriptions/<subscription-id>/resourceGroups/<rg-name>/providers/Microsoft.Network/virtualNetworks/<vnet-name>` — [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/virtual_network#import) |
| `azurerm_subnet` | `/subscriptions/<subscription-id>/resourceGroups/<rg-name>/providers/Microsoft.Network/virtualNetworks/<vnet-name>/subnets/<subnet-name>` — [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet#import) |
| `azurerm_network_security_group` | `/subscriptions/<subscription-id>/resourceGroups/<rg-name>/providers/Microsoft.Network/networkSecurityGroups/<nsg-name>` — [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_group#import) |
| `azurerm_network_security_rule` | `/subscriptions/<subscription-id>/resourceGroups/<rg-name>/providers/Microsoft.Network/networkSecurityGroups/<nsg-name>/securityRules/<rule-name>` — [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_rule#import) |
| `azurerm_subnet_network_security_group_association` | Uses the subnet resource ID — verify on [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet_network_security_group_association#import). |
| `azurerm_firewall` | `/subscriptions/<subscription-id>/resourceGroups/<rg-name>/providers/Microsoft.Network/azureFirewalls/<fw-name>` — [Registry docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/firewall#import) |

## Common `ignore_changes` Cases

- **`azurerm_virtual_network.subnet`:** Avoid mixing inline subnets with standalone `azurerm_subnet` resources. If legacy state used inline blocks, split them cleanly before refactoring.
- **`azurerm_firewall.ip_configuration`:** Check `public_ip_address_id` and `subnet_id` carefully — changing `AzureFirewallSubnet` forces replacement.
- **Route tables / NSGs managed by AKS (`MC_*`):** Never import platform-managed network objects; see `scripts/gen-tiering.py` skip rules.
