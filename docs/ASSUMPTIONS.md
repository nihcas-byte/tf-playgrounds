# Assumptions & Open Questions

Because this repository was built without live access to the customer's Azure subscription, the following assumptions were made using conventional platform engineering defaults.

## Recorded Assumptions

| # | Area | Assumption | Rationale / Reference |
| --- | --- | --- | --- |
| 1 | Workspace location | Created the repository at `/home/antigravity/infra-azure`, separate from the empty attached repository `nihcas-byte/tf-playgrounds`. | The prompt explicitly requested a repository named `infra-azure` in the current workspace. |
| 2 | Environment layout | Single environment directory `stacks/prod/{shared,network,compute,paas}` matching the requested layout. | Additional environments (`dev`, `staging`) can copy the same stack structure and use separate state keys or containers. |
| 3 | Pinned tool versions | `bootstrap/variables.tf` pins Terraform `1.9.8`, tflint `0.53.0`, Checkov `3.2.257`, aztfexport `0.15.0`, and GitHub runner `2.320.0`. | Operators should review and bump to currently approved internal versions before applying `bootstrap/`. |
| 4 | Runner placement | Both runner VMs are placed in a single pre-existing subnet (`var.runner_subnet_id`) with outbound HTTPS egress. | Matches the prompt requirement; NSG/firewall rules must allow GitHub and Azure endpoints documented in `docs/security.md`. |
| 5 | `backend.hcl` staging on runners | `terraform.yml` and `terraform-drift.yml` expect `backend.hcl` at `${{ github.workspace }}/backend.hcl`. | Keeps shared backend settings in one gitignored file at repo root. Note: `actions/checkout` cleans the workspace between runs unless `backend.hcl` is injected during the run or stored outside the checkout dir; see Open Question #4. |
| 6 | Secure defaults vs legacy brownfield defaults | `modules/storage-account` and `modules/linux-web-app` default to hardened settings (`shared_access_key_enabled = false`, `allow_nested_items_to_be_public = false`, `https_only = true`, `ftps_state = "Disabled"`, `minimum_tls_version = "1.2"`). | Satisfies both module security defaults and brownfield zero-diff imports: callers pass live values explicitly when legacy resources differ, then harden them in follow-up PRs. |
| 7 | `azurerm_storage_container` in 4.x | Uses `storage_account_id` instead of deprecated `storage_account_name`, and uses `.id` as RBAC `scope` in `bootstrap/main.tf`. | Reflects `hashicorp/azurerm` 4.x behavior confirmed against upstream issues #27942 and #29773. |
| 8 | Optional resources without `count` | Optional singletons (e.g. `azurerm_private_endpoint.tfstate`) and optional nested blocks use `for_each` over a 0-or-1-element map (`? { default = ... } : {}`). | Strictly complies with the "never use `count`" hard rule. |
| 9 | GitHub Actions version pinning | Workflows pin major tags (`@v4`, `@v3`, `@v5`). | Recommended hardening for production: replace tags with full 40-char commit SHAs (managed by Dependabot) if required by org security policy. |
| 10 | `aztft` CLI invocation | `scripts/gen-imports.sh` invokes `aztft "${rid}"` and checks for an `azurerm_*` response. | Flag names vary across `aztft` releases; operators should verify with `aztft --help` before bulk drafting. |
| 11 | Checkov baseline skips | `.checkov.yaml` skips `CKV_AZURE_59`, `CKV2_AZURE_1`, `CKV2_AZURE_18`, `CKV_AZURE_33`, `CKV2_AZURE_21`, and `CKV2_AZURE_33` with inline justifications. | Reflects bootstrap/brownfield realities (optional private endpoint off by default, CMK deferred, diagnostics/logging deferred to `shared` stack). |
| 12 | `id-tf-apply` RBAC limitations | `id-tf-apply` has `Contributor` (not `User Access Administrator` or `Owner`). | Prevents privilege escalation via PR; RBAC role assignments require break-glass elevation. |
| 13 | Key Vault RBAC model | `stacks/prod/shared/main.tf` sets `rbac_authorization_enabled = true` on `azurerm_key_vault.platform`. | Preferred modern Azure pattern; legacy access-policy vaults must set `false` during initial import. |
| 14 | Ubuntu 24.04 runner image | `bootstrap/main.tf` uses `Canonical` / `ubuntu-24_04-lts` / `server` / `latest`. | Matches standard Azure Marketplace URN for Ubuntu 24.04 LTS Gen2. |

## Open Questions for the Customer

1. **Naming & tagging standards:** What naming convention, required tags, and Azure Policy `Modify`/`Deny` policies apply to the subscription?
2. **Existing resource groups & networks:** What is the exact `runner_subnet_id`, and does the runner subnet already have outbound egress (NAT Gateway / Azure Firewall) to GitHub and Azure endpoints?
3. **Private Endpoint & DNS:** Do you already have a `privatelink.blob.core.windows.net` Private DNS Zone linked to the hub VNet so `enable_private_endpoint = true` can be turned on during or immediately after bootstrap?
4. **`backend.hcl` distribution on self-hosted runners:** Because `actions/checkout` cleans the workspace, do you prefer generating `backend.hcl` in the workflow from non-secret GitHub repository variables, or symlinking a runner-local `/etc/infra-azure/backend.hcl` into the workspace?
5. **Non-production environments:** Are there separate dev/staging subscriptions requiring matching `stacks/dev` and `stacks/staging` directories?
6. **RBAC management:** Will `azurerm_role_assignment` resources be managed by Terraform (requiring a separate scoped privilege or break-glass workflow), or managed externally (e.g. Entra Privileged Identity Management)?
7. **Legacy resources:** Are there Windows VMs, AKS clusters, SQL Managed Instances, or classic resources that need dedicated modules in Wave 2+?
8. **Customer-managed keys (CMK) & diagnostic settings:** Which Log Analytics workspace and Key Vault key-rotation policy should be used to clear the documented `.checkov.yaml` skips?
9. **Approval & break-glass owners:** Who are the real GitHub teams for `.github/CODEOWNERS` and the `prod` Environment required reviewers, and what is the incident paging channel for drift alerts?
