# Brownfield Migration Plan

Bringing an existing Azure subscription under Terraform management happens in six gated phases. Never skip a phase gate, and never combine initial import with configuration changes or hardening.

```mermaid
flowchart LR
  P0["Phase 0:<br/>Foundations"] --> G0{"Gate 0:<br/>State & runners online"}
  G0 --> P1["Phase 1:<br/>Discovery"]
  P1 --> G1{"Gate 1:<br/>tiering.csv approved"}
  G1 --> P2["Phase 2:<br/>Import (flat)"]
  P2 --> G2{"Gate 2:<br/>Zero-change plan"}
  G2 --> P3["Phase 3:<br/>Clean-up & Modules"]
  P3 --> G3{"Gate 3:<br/>Zero-change moved plan"}
  G3 --> P4["Phase 4:<br/>Validate & Drift"]
  P4 --> G4{"Gate 4:<br/>Clean nightly drift"}
  G4 --> P5["Phase 5:<br/>Cut Over"]
```

## Phase 0 — Foundations

**Goal:** Stand up remote state, managed identities, self-hosted runners, and GitHub governance.

1. Confirm assumptions and open questions in [ASSUMPTIONS.md](ASSUMPTIONS.md).
2. Apply `bootstrap/` once locally following [bootstrap/README.md](../bootstrap/README.md).
3. Migrate `bootstrap` state into `bootstrap.tfstate` inside `rg-platform-tfstate`.
4. Stage `backend.hcl` at the repo root workspace on both runners (or configure your approved secure staging mechanism).
5. Set GitHub repository variables (`ARM_TENANT_ID`, `ARM_SUBSCRIPTION_ID`, `TF_PLAN_CLIENT_ID`, `TF_APPLY_CLIENT_ID`, and `TF_ENFORCE_NO_CHANGES=true`).
6. Protect `main` with required status checks from `ci-static.yml`, `CODEOWNERS` review, and approval gates on the `prod` GitHub Environment.

**Gate 0:** Both runner VMs appear online (`tf-plan`, `tf-apply`), `bootstrap.tfstate` lives remotely, and `ci-static.yml` passes on a test PR.

## Phase 1 — Discovery

**Goal:** Produce a complete, read-only inventory and agree on scope.

1. Run `scripts/inventory.sh --subscription <subscription-id> --out-dir inventory`.
2. Run `scripts/gen-tiering.py --inventory-dir inventory --output inventory/tiering.csv`.
3. Review every row in `inventory/tiering.csv` with workload owners:
   - Confirm platform-managed items (`MC_*`, `NetworkWatcherRG`, VMSS instance NICs/disks) are `skip`.
   - Assign remaining `unclassified` / `later` rows deliberately.
   - Verify resource import order per stack (`shared` → `network` → `compute` → `paas`).

**Gate 1:** Signed-off `inventory/tiering.csv` with zero unreviewed resources in Wave 1.

## Phase 2 — Import (Flat)

**Goal:** Bring Wave 1 resources into each stack's remote state matching live Azure exactly.

1. Work one stack at a time: `shared` → `network` → `compute` → `paas`.
2. Option A (bulk): prepare mapping file from `tiering.csv` and run `scripts/run-aztfexport.sh --append --mapping <file> --state-key <stack>.tfstate --out-dir stacks/prod/<stack>`.
3. Option B (targeted): run `scripts/gen-imports.sh --tiering inventory/tiering.csv --stack stacks/prod/<stack>` and review `inventory/unmapped.txt`.
4. Resolve any plan diffs using [troubleshooting.md](troubleshooting.md) — **change HCL to match Azure, never change Azure to match HCL**.

**Gate 2:** `scripts/check-plan.sh --dir stacks/prod/<stack> --fail-on-change` exits `0` (`0 to add, 0 to change, 0 to destroy`) for every Wave 1 stack.

## Phase 3 — Clean-Up & Module Refactoring

**Goal:** Replace flat `res-N` resources with single-instance modules driven by `for_each` maps and remove temporary import blocks.

1. Follow [runbooks/refactor-to-modules.md](runbooks/refactor-to-modules.md).
2. Run `scripts/gen-moved-and-tfvars.py` to generate `moved.tf` and `generated.auto.tfvars.json`.
3. Merge `tfvars` entries into the stack's `terraform.tfvars` (and keep `terraform.tfvars.example` aligned).
4. Review `terraform plan` carefully: only **move** actions (`# ... has moved to ...`) are permitted — zero adds, zero changes, zero destroys.
5. Remove `imports.tf` and (after the apply records the new addresses) remove `moved.tf` in a follow-up PR.

**Gate 3:** `TF_ENFORCE_NO_CHANGES=true` plan passes with zero resource changes after refactor.

## Phase 4 — Validate & Drift Baseline

**Goal:** Confirm pipelines, security scans, and operational runbooks work end to end.

1. Enable and run `terraform-drift.yml` manually (`workflow_dispatch`) and verify all four stacks exit `0`.
2. Review Checkov soft-fail output in `terraform.yml`; create backlog tickets for real findings (do not silently add skips).
3. Run a tabletop restore drill using [runbooks/recover-state.md](runbooks/recover-state.md) on a non-critical test blob or verify blob versioning retention.
4. Confirm secret hygiene: no state files, `.tfplan` files, keys, or tokens in git history.

**Gate 4:** Nightly drift check passes green for 5 consecutive business days.

## Phase 5 — Cut Over

**Goal:** Make Terraform + GitHub Actions the sole write path for managed resources.

1. Set `TF_ENFORCE_NO_CHANGES=false` (or remove it) so planned changes are allowed on reviewed PRs.
2. Restrict manual Portal/CLI write roles for humans on managed resource groups (move operators to `Reader` + PIM-eligible break-glass access).
3. Announce the change freeze exception and cut-over date to application teams.
4. Track any deferred `later` resources as follow-on migration waves repeating Phases 1–4.

## Migration Checklist

- [ ] Phase 0 complete — `bootstrap` migrated, runners online, GitHub vars set
- [ ] Phase 1 complete — `inventory/tiering.csv` reviewed and signed off
- [ ] Phase 2 complete — `shared` zero-change import
- [ ] Phase 2 complete — `network` zero-change import
- [ ] Phase 2 complete — `compute` zero-change import
- [ ] Phase 2 complete — `paas` zero-change import
- [ ] Phase 3 complete — flat resources refactored to modules via `moved` blocks
- [ ] Phase 4 complete — drift check green for 5 consecutive days
- [ ] Phase 5 complete — Portal write access restricted, break-glass tested
