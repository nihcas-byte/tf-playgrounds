# ADR 0003: One State File per Architectural Layer

## Status
Accepted

## Context
A single monolithic state file for an entire Azure subscription slows down plans, locks the entire platform during every change, and puts low-churn networking/shared singletons in the same blast radius as frequently changing compute and PaaS workloads.

## Decision
Split production into four stacks with independent `azurerm` backend state keys inside the shared `tfstate` container:
- `stacks/prod/shared` → `shared.tfstate`
- `stacks/prod/network` → `network.tfstate`
- `stacks/prod/compute` → `compute.tfstate`
- `stacks/prod/paas` → `paas.tfstate`

(`bootstrap/` uses `bootstrap.tfstate` after its one-time local apply.)

Each stack has an empty `backend "azurerm" {}` block and receives shared settings from root `backend.hcl` via `-backend-config`.

## Consequences
- **Positive:** Smaller blast radius, faster parallel plans in CI matrix, clearer `CODEOWNERS` and import-wave sequencing (`shared` → `network` → `compute` → `paas`), and safer state recovery.
- **Negative:** Cross-stack references must be passed via variables/data sources (or remote state outputs if adopted later), and `terraform.yml` runs `apply` sequentially (`max-parallel: 1`).
