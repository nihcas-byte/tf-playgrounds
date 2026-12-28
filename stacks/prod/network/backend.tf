# Empty backend block populated at init time with:
#   terraform init \
#     -backend-config=../../../backend.hcl \
#     -backend-config="key=network.tfstate"
terraform {
  backend "azurerm" {}
}
