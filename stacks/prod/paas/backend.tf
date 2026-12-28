# Empty backend block populated at init time with:
#   terraform init \
#     -backend-config=../../../backend.hcl \
#     -backend-config="key=paas.tfstate"
terraform {
  backend "azurerm" {}
}
