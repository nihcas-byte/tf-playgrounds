output "tfstate_resource_group_name" {
  description = "Name of the resource group containing the remote state storage account."
  value       = azurerm_resource_group.this.name
}

output "tfstate_storage_account_name" {
  description = "Name of the Terraform remote state storage account."
  value       = azurerm_storage_account.tfstate.name
}

output "tfstate_storage_account_id" {
  description = "Azure resource ID of the Terraform remote state storage account."
  value       = azurerm_storage_account.tfstate.id
}

output "tfstate_container_name" {
  description = "Name of the blob container storing Terraform state files."
  value       = azurerm_storage_container.tfstate.name
}

output "tf_plan_client_id" {
  description = "Client ID of the id-tf-plan user-assigned managed identity (set GitHub repo variable TF_PLAN_CLIENT_ID)."
  value       = azurerm_user_assigned_identity.runners["tf_plan"].client_id
}

output "tf_plan_principal_id" {
  description = "Principal (object) ID of the id-tf-plan user-assigned managed identity."
  value       = azurerm_user_assigned_identity.runners["tf_plan"].principal_id
}

output "tf_apply_client_id" {
  description = "Client ID of the id-tf-apply user-assigned managed identity (set GitHub repo variable TF_APPLY_CLIENT_ID)."
  value       = azurerm_user_assigned_identity.runners["tf_apply"].client_id
}

output "tf_apply_principal_id" {
  description = "Principal (object) ID of the id-tf-apply user-assigned managed identity."
  value       = azurerm_user_assigned_identity.runners["tf_apply"].principal_id
}

output "runner_vm_ids" {
  description = "Map of runner role (plan, apply) to runner VM resource IDs."
  value       = { for k, v in azurerm_linux_virtual_machine.runner : k => v.id }
}

output "runner_private_ips" {
  description = "Map of runner role (plan, apply) to runner VM private IP addresses."
  value       = { for k, v in azurerm_network_interface.runner : k => v.private_ip_address }
}
