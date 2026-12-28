output "id" {
  description = "Azure resource ID of the Linux Virtual Machine."
  value       = azurerm_linux_virtual_machine.this.id
}

output "name" {
  description = "Name of the Linux Virtual Machine."
  value       = azurerm_linux_virtual_machine.this.name
}

output "nic_id" {
  description = "Azure resource ID of the primary Network Interface."
  value       = azurerm_network_interface.this.id
}

output "private_ip_address" {
  description = "Private IP address assigned to the primary Network Interface."
  value       = azurerm_network_interface.this.private_ip_address
}

output "data_disk_ids" {
  description = "Map of logical data disk key to managed disk resource ID."
  value       = { for k, v in azurerm_managed_disk.data : k => v.id }
}
