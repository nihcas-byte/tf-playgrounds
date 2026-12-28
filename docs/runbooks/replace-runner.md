# Runbook: Replace a Self-Hosted Runner VM

Use this runbook to rebuild `vm-gh-runner-tf-plan` or `vm-gh-runner-tf-apply` after OS end-of-life, tool version bumps, runner agent corruption, or suspected compromise.

Because `bootstrap/main.tf` ignores changes to `custom_data` after initial boot, updating pinned versions in `bootstrap/variables.tf` does not mutate running VMs — you replace the specific runner VM explicitly.

## Steps

1. **Generate a fresh registration token in GitHub:**
   Navigate to **Settings → Actions → Runners → New self-hosted runner** and copy the short-lived registration token for the runner being replaced (`plan` or `apply`).

2. **Remove the old offline/compromised runner from GitHub** (wait until no job is actively executing on it).

3. **Set the replacement token in your operator shell** (never commit it):
   ```bash
   export TF_VAR_tf_plan_runner_registration_token="<new-token-if-replacing-plan>"
   export TF_VAR_tf_apply_runner_registration_token="<new-token-if-replacing-apply>"
   ```
   (Provide a placeholder value for the unchanged runner token so variable validation passes; it will not be re-applied because `custom_data` is ignored on the untouched VM.)

4. **Replace only the target VM instance using `-replace`:**
   ```bash
   cd bootstrap
   terraform init \
     -backend-config=../backend.hcl \
     -backend-config="key=bootstrap.tfstate"

   # Replace ONLY the desired runner key: "plan" or "apply"
   terraform plan \
     -replace='azurerm_linux_virtual_machine.runner["plan"]' \
     -out=replace-runner.tfplan
   ```
   Review the plan carefully: **only** the targeted runner VM (and its OS disk) should be replaced. The managed identity, role assignments, storage account, and the other runner VM must remain untouched.

5. **Apply the reviewed plan** (never use `-auto-approve`):
   ```bash
   terraform apply replace-runner.tfplan
   rm -f replace-runner.tfplan
   unset TF_VAR_tf_plan_runner_registration_token TF_VAR_tf_apply_runner_registration_token
   ```

6. **Verify the new runner registers cleanly:**
   - Check GitHub **Settings → Actions → Runners** shows the runner **Idle** with labels `self-hosted`, `linux`, and `tf-plan` (or `tf-apply`).
   - Optionally inspect cloud-init logs via Azure Bastion / private SSH:
     ```bash
     sudo tail -n 100 /var/log/cloud-init-output.log
     sudo systemctl status actions.runner.*
     ```

7. **Verify with a smoke check:**
   Trigger `terraform-drift.yml` manually (`workflow_dispatch`) to confirm `tf-plan` runner health and Managed Identity token retrieval.
