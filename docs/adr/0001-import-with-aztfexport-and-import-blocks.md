# ADR 0001: Import with `aztfexport` and Native `import {}` Blocks

## Status
Accepted

## Context
An existing production Azure subscription (IaaS, PaaS, network, compute) must be brought under Terraform management without downtime, drift, or destructive replacements. Writing HCL by hand for hundreds of legacy resources is slow and error-prone, while blindly running `aztfexport` leaves flat `res-N` resources and inline child blocks that do not reflect target architecture.

## Decision
Use **both** tools where each fits best:
- **`aztfexport map`** (via `scripts/run-aztfexport.sh`) for bulk export of well-understood resource groups into an initial flat state matching live Azure exactly.
- **Native Terraform `import {}` blocks** (drafted via `scripts/gen-imports.sh` using `aztft`) for targeted, PR-reviewed imports into existing stacks and modules.

In both cases, import HCL is reconciled to match live Azure **before** refactoring into reusable modules.

## Consequences
- **Positive:** Fast discovery-to-zero-change path; PR-reviewable import blocks; full Git history; easy handling of exceptions recorded in `inventory/unmapped.txt`.
- **Negative:** Initial exported HCL contains flat `res-N` addresses and occasional inline child blocks that require a Phase 3 cleanup pass.
