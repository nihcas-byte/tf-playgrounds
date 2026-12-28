# ADR 0002: Two User-Assigned Managed Identities (`id-tf-plan` and `id-tf-apply`)

## Status
Accepted

## Context
Pull requests run untrusted or unreviewed code changes and must produce accurate `terraform plan` output against live Azure and remote state. Using a single privileged identity for both PR plans and `main` applies violates least privilege and increases blast radius if the plan job or runner is compromised.

## Decision
Provision two separate user-assigned managed identities in `bootstrap/main.tf`:
- **`id-tf-plan`:** `Reader` on the subscription + `Storage Blob Data Contributor` on the `tfstate` container (needed solely for state locking leases). Used by PR plans and nightly `terraform-drift.yml`.
- **`id-tf-apply`:** `Contributor` on the subscription + `Storage Blob Data Contributor` on the `tfstate` container. Used only on `push` to `main` inside the protected `prod` GitHub Environment.

Neither identity receives `Owner` or `User Access Administrator`.

## Consequences
- **Positive:** PRs and drift checks cannot mutate Azure resources; compromised `tf-plan` runner cannot modify production; no privilege escalation via Terraform.
- **Negative:** `azurerm_role_assignment` changes cannot run under `id-tf-apply` and require break-glass / external RBAC management. `id-tf-plan` still requires write access on the `tfstate` container for blob lease locking.
