# Architecture

This document describes the identities, runner topology, state layout, and CI/CD execution flow for `infra-azure`.

## Components

### 1. User-Assigned Managed Identities

Created in `bootstrap/main.tf` inside `rg-platform-tfstate`:

| Identity | Subscription Role | State Container Role | Used By |
| --- | --- | --- | --- |
| `id-tf-plan` | `Reader` | `Storage Blob Data Contributor` on `tfstate` | `plan` job in `terraform.yml`, nightly `terraform-drift.yml` |
| `id-tf-apply` | `Contributor` | `Storage Blob Data Contributor` on `tfstate` | `apply` job in `terraform.yml` (`environment: prod`) |

Why `Storage Blob Data Contributor` on `id-tf-plan`? Terraform writes and releases a state lock lease blob during `terraform plan` (unless `-lock=false` is passed). Granting the role strictly at the `tfstate` **container** scope prevents access to any other container.

Neither identity has `User Access Administrator` or `Owner`, preventing privilege escalation through Terraform PRs unless explicitly escalated via break-glass (see [runbooks/break-glass-access.md](runbooks/break-glass-access.md)).

### 2. Self-Hosted Runner VMs

Two Ubuntu 24.04 LTS VMs deployed in `var.runner_subnet_id` with **no public IP addresses** and **SSH key authentication only**:

- `vm-gh-runner-tf-plan`
  - Attached identity: `id-tf-plan` **only**
  - GitHub labels: `self-hosted`, `linux`, `tf-plan`
- `vm-gh-runner-tf-apply`
  - Attached identity: `id-tf-apply` **only**
  - GitHub labels: `self-hosted`, `linux`, `tf-apply`

`bootstrap/cloud-init.tftpl` installs Azure CLI, Terraform, `tflint`, `checkov`, `jq`, and `aztfexport` (pinned via `bootstrap/variables.tf`) and registers each runner non-interactively using a short-lived sensitive registration token.

### 3. Remote State Layout

A single `Standard_GRS` storage account (`azurerm_storage_account.tfstate`) with:
- `shared_access_key_enabled = false` (Microsoft Entra ID only)
- `allow_nested_items_to_be_public = false`
- `min_tls_version = "TLS1_2"` and `https_traffic_only_enabled = true`
- `default_to_oauth_authentication = true`
- Blob versioning enabled, 30-day blob soft delete, 30-day container soft delete
- Optional Private Endpoint (`enable_private_endpoint = false` by default)

Each stack uses an empty `backend "azurerm" {}` block and receives shared settings from root `backend.hcl` plus its own state blob key:

| Stack Directory | State Key | Layer Responsibility |
| --- | --- | --- |
| `bootstrap/` | `bootstrap.tfstate` | Foundation (migrated from local after initial apply) |
| `stacks/prod/shared` | `shared.tfstate` | Shared RG, Log Analytics, Key Vault, shared Storage Accounts |
| `stacks/prod/network` | `network.tfstate` | Hub VNet, subnets, Firewall, Public IP, NSGs |
| `stacks/prod/compute` | `compute.tfstate` | Linux VMs, NICs, managed data disks |
| `stacks/prod/paas` | `paas.tfstate` | App Service Plan, Linux Web Apps, app Storage Accounts |

## Pipeline Execution Flow

```mermaid
sequenceDiagram
  actor Dev as Engineer
  participant GH as GitHub Actions
  participant Hosted as GitHub-hosted Runner<br/>(ci-static.yml)
  participant PlanVM as vm-gh-runner-tf-plan<br/>(id-tf-plan)
  participant State as tfstate Container<br/>(Entra auth)
  participant ApplyVM as vm-gh-runner-tf-apply<br/>(id-tf-apply)
  participant Azure as Azure Resources

  Dev->>GH: Open Pull Request
  par Static checks (no Azure)
    GH->>Hosted: fmt, validate, test, tflint, checkov, shellcheck, pytest, actionlint, markdownlint
  and Plan matrix (shared, network, compute, paas)
    GH->>PlanVM: Run terraform plan -detailed-exitcode -out=tfplan
    PlanVM->>State: Acquire lease & read <stack>.tfstate (ARM_USE_MSI=true)
    PlanVM->>Azure: Refresh resources (Reader)
    PlanVM-->>GH: Post plan summary (no tfplan upload on PR)
  end

  Dev->>GH: Merge PR to main (after review & CODEOWNERS)
  GH->>PlanVM: Re-run plan & upload tfplan artifact (1-day retention)
  GH->>ApplyVM: Wait for prod Environment approval
  ApplyVM->>GH: Download saved tfplan
  ApplyVM->>State: Acquire lease & lock <stack>.tfstate
  ApplyVM->>Azure: Apply saved tfplan (max-parallel: 1, no -auto-approve)
  ApplyVM->>State: Write updated state & release lease
```

## Related Decisions

- [ADR 0002: Two Managed Identities](adr/0002-two-managed-identities.md)
- [ADR 0003: One State Per Layer](adr/0003-one-state-per-layer.md)
- [ADR 0004: Self-Hosted Runners with Managed Identity](adr/0004-self-hosted-runners-with-managed-identity.md)
