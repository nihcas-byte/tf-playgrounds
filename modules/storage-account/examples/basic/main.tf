module "storage_account" {
  source = "../../"

  name                = "stexample0001"
  resource_group_name = "rg-shared-example"
  location            = "eastus2"

  config = {
    account_replication_type = "GRS"
    blob_properties = {
      versioning_enabled              = true
      delete_retention_days           = 30
      container_delete_retention_days = 30
    }
  }

  containers = {
    data = {
      name = "data"
    }
  }

  tags = {
    environment = "example"
    managed_by  = "terraform"
  }
}
