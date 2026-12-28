# ADR 0004: Self-Hosted Runners with Managed Identity Authentication

## Status
Accepted

## Context
Azure-facing Terraform pipelines must authenticate without long-lived client secrets, access private/restricted networks when the optional state Private Endpoint is enabled, and keep `plan` and `apply` credentials strictly separated.

## Decision
Deploy two dedicated Ubuntu 24.04 LTS self-hosted GitHub Actions runner VMs (`vm-gh-runner-tf-plan` and `vm-gh-runner-tf-apply`) in `bootstrap/main.tf` with:
- No public IP addresses, SSH key authentication only.
- One user-assigned managed identity per VM (`id-tf-plan` on `tf-plan`, `id-tf-apply` on `tf-apply`).
- Workflows set `ARM_USE_MSI=true` and `ARM_CLIENT_ID` from non-secret GitHub repository variables.
- Purely static checks (`ci-static.yml`) stay on GitHub-hosted `ubuntu-latest` runners with zero Azure access.

## Consequences
- **Positive:** Zero Azure client secrets in GitHub; private network line-of-sight to the state storage Private Endpoint and internal Azure endpoints; hardware-level isolation between `tf-plan` and `tf-apply` identities.
- **Negative:** Platform team owns VM patching, egress firewall rules, and runner replacement (documented in `docs/runbooks/replace-runner.md`).
