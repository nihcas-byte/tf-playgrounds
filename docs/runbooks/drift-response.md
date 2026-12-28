# Runbook: Drift Response

`terraform-drift.yml` runs nightly at `02:00 UTC` on `vm-gh-runner-tf-plan` (`id-tf-plan`) and fails on any exit code other than `0`.

## Triage

1. Open the failed `Terraform Drift Detection` GitHub Actions run and read the `$GITHUB_STEP_SUMMARY` for each failed stack (`shared`, `network`, `compute`, `paas`).
2. Classify the exit code:
   - **Exit `1` (error):** Provider/auth/network/lock error. Check [../troubleshooting.md](../troubleshooting.md#6-403-authorizationfailure--key-based-authentication-is-not-permitted-on-refresh) or confirm no stale lock lease exists.
   - **Exit `2` (drift detected):** Live Azure differs from Terraform configuration.

## Investigate the Cause

Check Azure Activity Log for the drifted resource to identify **who/what** changed it and **why**:

```bash
az monitor activity-log list \
  --resource-id "<azure-resource-id>" \
  --offset 48h \
  --query "[].{time:eventTimestamp,caller:caller,op:operationName.localizedValue,status:status.localizedValue}" \
  -o table
```

## Choose One Resolution Path

| Drift Type | Action |
| --- | --- |
| **Unauthorized / accidental Portal edit** | Revert Azure by re-running `terraform.yml` (push/dispatch) after confirming the reverted change is safe and won't break live traffic. Remind the actor to use PRs. |
| **Legitimate emergency / incident fix** | Codify the live Azure change in a PR immediately so Terraform matches reality. Never revert an active incident mitigation blindly! |
| **Azure platform / Policy / deployment-agent mutation** | Add the authoritative policy tag/value to Terraform, or add a tightly scoped `lifecycle { ignore_changes = [...] }` entry with a justification comment and PR review. |
| **Resource deleted out-of-band** | Confirm whether deletion was intentional. If intentional, remove it from Terraform config (and `terraform.tfvars`). If accidental, recreate via reviewed PR or restore from backup before applying. |

## Verify Resolution

Re-run `terraform-drift.yml` via `workflow_dispatch` and confirm all four stacks exit `0`.
