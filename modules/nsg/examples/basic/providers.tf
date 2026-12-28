variable "subscription_id" {
  description = "Azure subscription ID."
  type        = string
}

provider "azurerm" {
  subscription_id                 = var.subscription_id
  resource_provider_registrations = "none"
  storage_use_azuread             = true

  features {}
}
