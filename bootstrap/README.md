# Bootstrap

This directory creates the foundational resources **once**, executed interactively by a human operator with local state, after which its state is migrated into the newly created Azure Storage backend.

## Resources Created

- Resource group: `rg-platform-tfstate` (configurable via `var.resource_group_name`)
- Storage account (`azurerm_storage_account.tfstate`):
  - `Standard_GRS`, `StorageV2`, `min_tls_version = "TLS1_2"`
  - `https_traffic_only_enabled = true`
  - `shared_access_key_enabled = false`
  - `allow_nested_items_to_be_public = false`
  - `default_to_oauth_authentication = true`
  - Blob versioning enabled, 30-day blob soft delete, 30-day container soft delete
- Blob container `tfstate` (`azurerm_storage_container.tfstate`) using `storage_account_id`
- Optional Private Endpoint (`azurerm_private_endpoint.tfstate`), **disabled by default** (`enable_private_endpoint = false`)
- Two user-assigned managed identities:
  - `id-tf-plan` — `Reader` on the subscription + `Storage Blob Data Contributor` on the `tfstate` container
  - `id-tf-apply` — `Contributor` on the subscription + `Storage Blob Data Contributor` on the `tfstate` container
- Two Ubuntu 24.04 LTS self-hosted GitHub Actions runner VMs (`vm-gh-runner-tf-plan` and `vm-gh-runner-tf-apply`):
  - Placed in `var.runner_subnet_id`, no public IP, SSH key authentication only
  - Assigned only their own managed identity
  - Bootstrapped with `cloud-init.tftpl` installing Azure CLI, Terraform, tflint, checkov, jq, and aztfexport (pinned by variables) and registering the runner with label `tf-plan` or `tf-apply`

> **Note:** Check the pinned versions in `variables.tf` before applying and update them to the current approved versions if needed. Verify the exact `aztfexport` release tarball/zip asset name on the [Azure/aztfexport releases page](https://github.com/Azure/aztfexport/releases) if changing `aztfexport_version`.

## Prerequisites

1. An existing Azure VNet and subnet for the runner VMs (`runner_subnet_id`) with outbound HTTPS access (see [docs/security.md](../docs/security.md#runner-egress-allow-list)).
2. Operator permissions on the target subscription: `Owner` (or `Contributor` + `User Access Administrator`) to create resources and assign RBAC roles, **plus** `Storage Blob Data Contributor` on the newly created `tfstate` container (required for `terraform init -migrate-state` because shared keys are disabled).
3. Two short-lived GitHub Actions runner registration tokens generated from GitHub: **Settings → Actions → Runners → New self-hosted runner**.
4. Required Azure resource providers already registered (`resource_provider_registrations = "none"` is set in `providers.tf`):
   - `Microsoft.Resources`
   - `Microsoft.Storage`
   - `Microsoft.ManagedIdentity`
   - `Microsoft.Authorization`
   - `Microsoft.Network`
   - `Microsoft.Compute`

## Exact Apply Order

1. **Authenticate locally** (human operator only):
   ```bash
   az login
   az account set --subscription "<subscription-id>"
   ```

2. **Prepare variables** (do not commit `terraform.tfvars` or tokens):
   ```bash
   cd bootstrap
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars and fill in all <placeholders> except the tokens.
   export TF_VAR_tf_plan_runner_registration_token="<token-from-github>"
   export TF_VAR_tf_apply_runner_registration_token="<token-from-github>"
   ```

3. **Initialize, validate, and plan**:
   ```bash
   terraform init
   terraform validate
   terraform plan -out=bootstrap.tfplan
   ```

4. **Review the plan carefully, then apply** (never use `-auto-approve`):
   ```bash
   terraform apply bootstrap.tfplan
   rm -f bootstrap.tfplan
   ```

5. **Grant yourself temporary data-plane access to migrate state** (since `shared_access_key_enabled = false`):
   Assign your operator Entra user `Storage Blob Data Contributor` on the `tfstate` container (via Azure Portal or `az role assignment create`), and wait 1–2 minutes for RBAC propagation. Remove it after migration if policy requires.

6. **Create root `backend.hcl` and migrate bootstrap state**:
   ```bash
   cd ..
   cp backend.hcl.example backend.hcl
   # Edit backend.hcl with the output storage account name, subscription ID, and tenant ID.

   cd bootstrap
   cp backend.tf.example backend.tf
   terraform init -migrate-state \
     -backend-config=../backend.hcl \
     -backend-config="key=bootstrap.tfstate"
   ```
   Confirm `bootstrap.tfstate` exists in the `tfstate` container and delete the local `terraform.tfstate` / `terraform.tfstate.backup` files only after confirming remote state works via `terraform plan`.

7. **Configure GitHub repository variables** (Settings → Secrets and variables → Actions → Variables):
   - `ARM_TENANT_ID`: `<tenant-id>`
   - `ARM_SUBSCRIPTION_ID`: `<subscription-id>`
   - `TF_PLAN_CLIENT_ID`: output `tf_plan_client_id`
   - `TF_APPLY_CLIENT_ID`: output `tf_apply_client_id`
   - `TF_ENFORCE_NO_CHANGES`: `true` (optional; enable during brownfield import/refactor waves)

8. **Verify runners are online** in GitHub (**Settings → Actions → Runners**):
   - `vm-gh-runner-tf-plan` with labels `self-hosted`, `linux`, `tf-plan`
   - `vm-gh-runner-tf-apply` with labels `self-hosted`, `linux`, `tf-apply`

## Optional Private Endpoint

The state storage account ships with `enable_private_endpoint = false` so initial bootstrap works without pre-existing Private DNS wiring. To lock down the state account over private networking:

1. Set `enable_private_endpoint = true`.
2. Set `private_endpoint_subnet_id` to a subnet reachable from the runner VMs and operator workstations/VPN.
3. Optionally set `private_dns_zone_id` to your `privatelink.blob.core.windows.net` Private DNS Zone ID.
4. Plan and apply, verify DNS resolves `<state_storage_account_name>.blob.core.windows.net` to the private IP from both runner VMs and operator machines, and only then set `storage_public_network_access_enabled = false`.

## Provider Reference

- [`azurerm_storage_account`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_account)
- [`azurerm_storage_container`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_container)
- [`azurerm_private_endpoint`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/private_endpoint)
- [`azurerm_user_assigned_identity`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/user_assigned_identity)
- [`azurerm_role_assignment`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment)
- [`azurerm_linux_virtual_machine`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/linux_virtual_machine)
