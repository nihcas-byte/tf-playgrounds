# Runbook: Import a Resource

Use this procedure to bring a single existing Azure resource (or a small group of related resources) into one of the production stacks (`shared`, `network`, `compute`, or `paas`) with **zero changes**.

## Prerequisites

- Resource is listed in `inventory/tiering.csv` with `action = import` and the target `stack`.
- Local Azure CLI authenticated with `Reader` (or running on an authorized operator workstation) and `Storage Blob Data Contributor` on the `tfstate` container for reading state.
- `backend.hcl` present at repo root.
- `TF_ENFORCE_NO_CHANGES=true` set on GitHub (recommended during import waves).

## Steps

1. **Create a feature branch:**
   ```bash
   git checkout -b import/<stack>-<short-name>
   ```

2. **Find the exact resource ID and Terraform type:**
   ```bash
   az resource show --ids "<azure-resource-id>" --query "{id:id,type:type,location:location}" -o json
   aztft "<azure-resource-id>"
   ```
   If `aztft` cannot map the resource, check the [azurerm provider docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs) and record the ID in `inventory/unmapped.txt`.

3. **Draft an `import {}` block** in `stacks/prod/<stack>/imports.tf` (or run `scripts/gen-imports.sh`):
   ```hcl
   import {
     to = azurerm_network_security_group.res-0
     id = "/subscriptions/<subscription-id>/resourceGroups/<rg-name>/providers/Microsoft.Network/networkSecurityGroups/<nsg-name>"
   }
   ```

4. **Initialize the stack against remote state:**
   ```bash
   terraform -chdir=stacks/prod/<stack> init \
     -backend-config=../../../backend.hcl \
     -backend-config="key=<stack>.tfstate"
   ```

5. **Generate HCL (optional helper) and run plan:**
   ```bash
   terraform -chdir=stacks/prod/<stack> plan -generate-config-out=generated.tf
   ```
   Review `generated.tf` carefully:
   - Remove deprecated arguments.
   - Split inline child blocks (e.g. `security_rule {}`, `subnet {}`) into separate resources.
   - Never copy secrets or passwords into HCL.

6. **Verify zero changes:**
   ```bash
   scripts/check-plan.sh --dir stacks/prod/<stack> --fail-on-change
   ```
   If exit code is `2`, fix the HCL to match Azure using [../troubleshooting.md](../troubleshooting.md). Do **not** modify Azure to match HCL during an import PR.

7. **Open a Pull Request:**
   Commit the resource HCL and `imports.tf` (never commit `tfplan`, `.tfvars` with secrets, or state files). Confirm `terraform.yml` plan shows `0 to add, 0 to change, 0 to destroy` (import actions only).

8. **Merge and clean up:**
   After the `apply` job commits the imported resource into `<stack>.tfstate`, open a small follow-up PR removing the completed `import {}` block from `imports.tf`.

## Rollback

Before merge: close the PR — Azure and remote state are untouched.
After merge: follow [recover-state.md](recover-state.md) only if state was corrupted; removing an imported resource from Terraform management cleanly is done with a `removed { lifecycle { destroy = false } }` block (Terraform 1.7+).
