# infra-azure

Production Terraform repository for bringing an **existing Azure subscription** under Terraform management (brownfield import across IaaS, PaaS, network, and compute) and executing every subsequent change through GitHub Actions on self-hosted runners authenticating with Azure user-assigned managed identities.

> **Important:** This repository contains placeholders (`<subscription-id>`, `<tenant-id>`, `<org>/<repo>`, `<state_storage_account_name>`). No real IDs, credentials, client secrets, state files, or saved plan files are stored here.

## Architecture

```mermaid
flowchart LR
  subgraph GitHub["GitHub Repository (<org>/<repo>)"]
    PR["Pull Request"]
    Main["Push to main"]
    CI["ci-static.yml (GitHub-hosted, no Azure)"]
    WF["terraform.yml / terraform-drift.yml"]
  end

  subgraph Azure["Azure Subscription (<subscription-id>)"]
    subgraph Runners["rg-platform-tfstate (no public IPs)"]
      PlanVM["vm-gh-runner-tf-plan<br/>id-tf-plan (Reader)"]
      ApplyVM["vm-gh-runner-tf-apply<br/>id-tf-apply (Contributor)"]
    end

    subgraph State["Azure Storage Account (GRS, Entra auth only)"]
      Container["tfstate container<br/>shared.tfstate | network.tfstate<br/>compute.tfstate | paas.tfstate"]
    end

    Target["Existing Azure Resources<br/>(shared, network, compute, paas)"]
  end

  PR --> CI
  PR --> WF
  Main --> WF
  WF -->|"label: tf-plan"| PlanVM
  WF -->|"label: tf-apply (env: prod)"| ApplyVM
  PlanVM -->|"Storage Blob Data Contributor"| Container
  ApplyVM -->|"Storage Blob Data Contributor"| Container
  PlanVM -->|"Read / Refresh"| Target
  ApplyVM -->|"Apply saved tfplan"| Target
```

## Key Design Decisions

- **Toolchain:** Terraform `>= 1.9, < 2.0`, `hashicorp/azurerm ~> 4.0`.
- **Provider configuration:** `subscription_id = var.subscription_id`, `features {}`, `resource_provider_registrations = "none"`, `storage_use_azuread = true`.
- **Remote state:** `azurerm` backend with `use_azuread_auth = true`, shared settings in `backend.hcl` (copied from `backend.hcl.example`), one state key per stack (`<stack>.tfstate`).
- **Identity separation:** `id-tf-plan` (`Reader` + `Storage Blob Data Contributor`) plans PRs and drift checks; `id-tf-apply` (`Contributor` + `Storage Blob Data Contributor`) applies saved plans on `main` behind the `prod` GitHub Environment.
- **No `-auto-approve`, no `count`, no list-index keys:** All repeated resources and optional resources use `for_each` over maps with stable logical keys.

## Quick Start

### Offline checks (no Azure access required)

```bash
make fmt-check
make validate
make test
make pytest
make shellcheck
```

See [VERIFY.md](VERIFY.md) for the offline verification record.

### Brownfield rollout (human operator with Azure access)

1. Review [docs/ASSUMPTIONS.md](docs/ASSUMPTIONS.md) and confirm open customer questions.
2. Follow [bootstrap/README.md](bootstrap/README.md) to create `rg-platform-tfstate`, the state storage account, `id-tf-plan`, `id-tf-apply`, and the two runner VMs, then migrate `bootstrap` state into the remote backend.
3. Configure GitHub repository variables: `ARM_TENANT_ID`, `ARM_SUBSCRIPTION_ID`, `TF_PLAN_CLIENT_ID`, `TF_APPLY_CLIENT_ID` (and optionally `TF_ENFORCE_NO_CHANGES=true`).
4. Follow [docs/migration-plan.md](docs/migration-plan.md) phase by phase (Phases 0 through 5).

## Repository Map

| Path | Purpose |
| --- | --- |
| `backend.hcl.example` | Shared Entra-only `azurerm` backend settings template (copy to gitignored `backend.hcl`). |
| `Makefile` | Offline validation, test, lint, security scan, and docs targets. |
| `bootstrap/` | One-time foundation stack: state storage, identities, RBAC, optional private endpoint, and self-hosted runner VMs. |
| `modules/` | Single-instance reusable modules (`nsg`, `storage-account`, `linux-virtual-machine`, `linux-web-app`) with `examples/basic/` and `tests/basic.tftest.hcl`. |
| `stacks/prod/` | Layered production stacks: `shared`, `network`, `compute`, `paas`. |
| `scripts/` | Read-only discovery, tiering, import block drafting, `aztfexport` wrapper, refactor helper, plan exit-code checker, and `scripts/tests/`. |
| `inventory/` | Discovery documentation and empty `tiering.csv` template. |
| `.github/` | CI/CD workflows (`terraform.yml`, `terraform-drift.yml`, `ci-static.yml`), `CODEOWNERS`, PR template, and Dependabot config. |
| `docs/` | Architecture, migration plan, runbooks, security model, ADRs, troubleshooting, contributing guide, and assumptions. |
