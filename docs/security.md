# Security Model

This document covers the threat model, identity separation, runner egress controls, and state protection for `infra-azure`.

## Threat Model Summary

| Threat | Mitigation |
| --- | --- |
| Leaked long-lived Azure client secret | Eliminated: self-hosted runners use Azure user-assigned Managed Identities (`ARM_USE_MSI=true`, `ARM_CLIENT_ID`). Zero client secrets exist. |
| Pull request from untrusted branch modifying Azure | PRs only run `plan` on `vm-gh-runner-tf-plan` (`id-tf-plan`, `Reader` role). `apply` only runs on `push` to `main` behind the `prod` GitHub Environment and `CODEOWNERS`. |
| Compromise of `tf-plan` runner leading to infra tampering | `id-tf-plan` holds `Reader` on the subscription (no write permissions on workloads). Each runner VM carries only its own managed identity. |
| State file exposure (secrets in attributes) | Storage account has `shared_access_key_enabled = false`, `allow_nested_items_to_be_public = false`, `min_tls_version = "TLS1_2"`, Entra auth only (`use_azuread_auth = true`), and optional Private Endpoint. State and `.tfplan` files are gitignored. |
| Accidental state deletion or corruption | Blob versioning enabled + 30-day blob soft delete + 30-day container soft delete on `Standard_GRS` storage. |
| Unreviewed destructive change | No `-auto-approve` anywhere; `apply` executes the exact saved `tfplan` generated on `main`; PR template enforces plan review. |
| Privilege escalation via Terraform | Neither `id-tf-plan` nor `id-tf-apply` holds `Owner` or `User Access Administrator`. |
| Supply-chain compromise in GitHub Actions | `ci-static.yml` runs on GitHub-hosted runners with no Azure access; Dependabot keeps actions and Terraform constraints updated; orgs requiring immutable pins can convert tags to commit SHAs. |

## Plan / Apply Identity Split

- **`id-tf-plan`:** `Reader` (subscription) + `Storage Blob Data Contributor` (`tfstate` container).
- **`id-tf-apply`:** `Contributor` (subscription) + `Storage Blob Data Contributor` (`tfstate` container).
- **Important caveat:** Both identities have `Storage Blob Data Contributor` on the `tfstate` container because Terraform acquires a blob lease for locking during `plan`. Monitor `StorageWrite` / `StorageDelete` logs in Azure Storage diagnostic settings once wired to Log Analytics.
- **Note for `azurerm_role_assignment`:** Because `id-tf-apply` is `Contributor` (not `User Access Administrator`), RBAC changes require either a separate scoped role assignment or break-glass elevation (see [runbooks/break-glass-access.md](runbooks/break-glass-access.md)).

## Runner Egress Allow-List

Runner VMs have **no public IP addresses** and require outbound TCP/443 only. Configure Azure Firewall or NSG egress rules to allow:

### GitHub Actions Runner
- `github.com`
- `api.github.com`
- `*.actions.githubusercontent.com`
- `codeload.github.com`
- `objects.githubusercontent.com`
- `*.blob.core.windows.net` (artifact storage used by GitHub Actions — verify against [GitHub's official meta API](https://api.github.com/meta))

### Azure Control Plane & Entra ID
- `login.microsoftonline.com`
- `management.azure.com`
- `<state_storage_account_name>.blob.core.windows.net` (over Private Endpoint once enabled)
- Azure Instance Metadata Service (IMDS): `169.254.169.254:80` (required for Managed Identity token retrieval — link-local, never leaves the VM host)

### Terraform & Static Analysis Tooling
- `registry.terraform.io`
- `releases.hashicorp.com`
- `checkpoint-api.hashicorp.com` (optional)
- `pypi.org` / `files.pythonhosted.org` (only if upgrading Checkov or during initial cloud-init)
- `packages.microsoft.com` / `aka.ms` (initial cloud-init Azure CLI install and OS patching)

> **Do not allow broad inbound access:** Keep inbound NSG rules denying all Internet traffic. Use Azure Bastion or private VPN + SSH keys for operator maintenance.

## State Protection Checklist

- [ ] `shared_access_key_enabled = false`
- [ ] `allow_nested_items_to_be_public = false`
- [ ] `min_tls_version = "TLS1_2"`
- [ ] `https_traffic_only_enabled = true`
- [ ] `default_to_oauth_authentication = true`
- [ ] `account_replication_type = "GRS"`
- [ ] Blob versioning enabled (`versioning_enabled = true`)
- [ ] 30-day blob and container soft delete
- [ ] Optional Private Endpoint enabled and `storage_public_network_access_enabled = false` after DNS verification
- [ ] Diagnostic settings enabled (post-import) forwarding StorageRead/Write/Delete logs to `azurerm_log_analytics_workspace.central`
- [ ] Resource lock (`CanNotDelete`) applied on `rg-platform-tfstate` after bootstrap completes

## Secret Handling Rules

1. Never store client secrets, storage account keys, SAS tokens, or SSH private keys in GitHub or git.
2. GitHub Actions uses **repository variables** (`ARM_TENANT_ID`, `ARM_SUBSCRIPTION_ID`, `TF_PLAN_CLIENT_ID`, `TF_APPLY_CLIENT_ID`), not secrets, because client IDs and tenant/subscription IDs are non-secret identifiers.
3. Short-lived runner registration tokens passed to `bootstrap/` via `TF_VAR_*` are marked `sensitive = true`, deleted by `cloud-init.tftpl` after registration, and excluded from `outputs.tf`.
4. `modules/storage-account` and `modules/linux-web-app` intentionally omit access keys, connection strings, and `site_credential` from outputs.
