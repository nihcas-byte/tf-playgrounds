# Intentionally omits site_credential and any sensitive publishing attributes.

output "id" {
  description = "Azure resource ID of the Linux Web App."
  value       = azurerm_linux_web_app.this.id
}

output "name" {
  description = "Name of the Linux Web App."
  value       = azurerm_linux_web_app.this.name
}

output "default_hostname" {
  description = "Default azurewebsites.net hostname of the Linux Web App."
  value       = azurerm_linux_web_app.this.default_hostname
}

output "outbound_ip_address_list" {
  description = "List of outbound IP addresses for the Linux Web App."
  value       = azurerm_linux_web_app.this.outbound_ip_address_list
}
