output "id" {
  description = "Azure resource ID of the Network Security Group."
  value       = azurerm_network_security_group.this.id
}

output "name" {
  description = "Name of the Network Security Group."
  value       = azurerm_network_security_group.this.name
}

output "rule_ids" {
  description = "Map of logical rule key to Azure resource ID of each Network Security Rule."
  value       = { for k, v in azurerm_network_security_rule.rules : k => v.id }
}
