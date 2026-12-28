# Runbook: Recover State (Restore a Previous Blob Version)

The `tfstate` storage account has **blob versioning**, **30-day blob soft delete**, and **30-day container soft delete** enabled on `Standard_GRS` storage. Use this runbook if a state file is corrupted, truncated, or accidentally deleted.

## Prerequisites

- Pause all GitHub Actions runs on the affected stack (disable workflow or coordinate freeze with the team).
- Operator holds `Storage Blob Data Contributor` on the `tfstate` container (temporary elevation via break-glass if needed — see [break-glass-access.md](break-glass-access.md)).
- Authentication uses Microsoft Entra ID (`--auth-mode login`) because shared keys are disabled.

## Scenario A: Restore a Previous Blob Version (State Corrupted)

1. **List available versions of the affected state blob** (for example `network.tfstate`):
   ```bash
   az storage blob list \
     --account-name "<state_storage_account_name>" \
     --container-name "tfstate" \
     --prefix "<stack>.tfstate" \
     --include v \
     --auth-mode login \
     --query "[].{name:name,versionId:versionId,isCurrent:isCurrentVersion,lastModified:properties.lastModified,size:properties.contentLength}" \
     -o table
   ```

2. **Check whether a lease is currently held** and inspect before copying:
   ```bash
   az storage blob show \
     --account-name "<state_storage_account_name>" \
     --container-name "tfstate" \
     --name "<stack>.tfstate" \
     --auth-mode login \
     --query "properties.lease"
   ```
   Only break a stuck lease after confirming no `terraform apply` is actively running!

3. **Download the current bad state and the target good version for comparison** (store outside git, delete afterward):
   ```bash
   mkdir -p /tmp/state-recovery && chmod 700 /tmp/state-recovery
   az storage blob download \
     --account-name "<state_storage_account_name>" \
     --container-name "tfstate" \
     --name "<stack>.tfstate" \
     --file /tmp/state-recovery/current.tfstate \
     --auth-mode login

   az storage blob download \
     --account-name "<state_storage_account_name>" \
     --container-name "tfstate" \
     --name "<stack>.tfstate" \
     --version-id "<good-version-id>" \
     --file /tmp/state-recovery/good.tfstate \
     --auth-mode login

   jq '.serial, (.resources | length)' /tmp/state-recovery/current.tfstate /tmp/state-recovery/good.tfstate
   ```

4. **Promote the chosen previous version** by copying it over the current blob (this creates a *new* current version so nothing is permanently lost):
   ```bash
   az storage blob copy start \
     --account-name "<state_storage_account_name>" \
     --destination-container "tfstate" \
     --destination-blob "<stack>.tfstate" \
     --source-container "tfstate" \
     --source-blob "<stack>.tfstate" \
     --source-blob-version "<good-version-id>" \
     --auth-mode login
   ```
   (Verify exact `--source-blob-version` flag support in your installed Azure CLI version with `az storage blob copy start --help`; alternatively upload `/tmp/state-recovery/good.tfstate` with `az storage blob upload --overwrite --auth-mode login`.)

5. **Verify against live Azure with a read-only plan:**
   ```bash
   scripts/check-plan.sh --dir stacks/prod/<stack>
   ```
   Review any drift between the restored state and Azure; import or reconcile missing resources before re-enabling CI.

6. **Delete local temporary copies immediately:**
   ```bash
   rm -rf /tmp/state-recovery
   ```

## Scenario B: Undelete a Soft-Deleted Blob

```bash
az storage blob undelete \
  --account-name "<state_storage_account_name>" \
  --container-name "tfstate" \
  --name "<stack>.tfstate" \
  --auth-mode login
```

## Post-Incident

- Document root cause, serial numbers, and timestamp in the incident ticket.
- Verify nightly `terraform-drift.yml` passes for the recovered stack.
