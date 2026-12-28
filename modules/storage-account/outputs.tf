# Intentionally omits access keys and connection strings so secrets never leak
# into root outputs, remote state outputs, or CI logs.

output "id" {
  description = "Azure resource ID of the Storage Account."
  value       = azurerm_storage_account.this.id
}

output "name" {
  description = "Name of the Storage Account."
  value       = azurerm_storage_account.this.name
}

output "primary_blob_endpoint" {
  description = "Primary Blob service endpoint URL."
  value       = azurerm_storage_account.this.primary_blob_endpoint
}

output "primary_blob_host" {
  description = "Primary Blob service hostname."
  value       = azurerm_storage_account.this.primary_blob_host
}

output "container_ids" {
  description = "Map of logical container key to Azure resource manager ID."
  value       = { for k, v in azurerm_storage_container.containers : k => v.id }
}
