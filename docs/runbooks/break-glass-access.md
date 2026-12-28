# Runbook: Break-Glass Access

Neither `id-tf-plan` nor `id-tf-apply` holds `Owner` or `User Access Administrator`, and humans are expected to use `Reader` during steady state (Phase 5). Use this runbook only for:

- Severe production outage where GitHub Actions or self-hosted runners are unavailable.
- Emergency `bootstrap/` recovery or state-storage RBAC restoration.
- Scoped RBAC / role assignment changes that `id-tf-apply` (`Contributor`) cannot perform.

## Prerequisites & Controls

- Break-glass uses dedicated emergency Entra ID accounts or Microsoft Entra **Privileged Identity Management (PIM)** time-bound elevation (preferred).
- Credentials live in an approved enterprise vault (never in git, CI, chat, or laptops).
- Every activation **must** emit an alert to the security/platform channel.

## Activation Procedure

1. **Open an incident ticket** stating the reason, affected stack(s), and expected duration (maximum 4 hours).
2. **Request approval** from at least one other platform owner / security approver (skip waiting only during P1 life-safety / total outage; notify retroactively within 15 minutes).
3. **Activate PIM elevation** (for example `Contributor`, `User Access Administrator`, or `Storage Blob Data Contributor` scoped as narrowly as possible) or retrieve the emergency account from the vault.
4. **Perform the minimum required action.** Prefer running reviewed Terraform from an operator workstation without `-auto-approve` over ad-hoc Portal edits:
   ```bash
   az login
   az account set --subscription "<subscription-id>"
   terraform -chdir=stacks/prod/<stack> init \
     -backend-config=../../../backend.hcl \
     -backend-config="key=<stack>.tfstate"
   terraform -chdir=stacks/prod/<stack> plan -lock-timeout=5m -out=emergency.tfplan
   # Review every line!
   terraform -chdir=stacks/prod/<stack> apply emergency.tfplan
   rm -f emergency.tfplan
   ```

## Deactivation & Post-Incident (within 24 hours)

1. Confirm PIM elevation has expired or revoke it explicitly; rotate emergency account credentials if a standalone break-glass account was used.
2. Backport every out-of-band change into a Pull Request in `infra-azure` so Terraform matches live Azure.
3. Run `terraform-drift.yml` manually (`workflow_dispatch`) and confirm all four stacks return exit code `0`.
4. Hold a blameless review covering whether the gap should be addressed by automation or a safer permanent workflow.
