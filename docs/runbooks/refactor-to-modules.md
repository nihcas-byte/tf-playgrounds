# Runbook: Refactor Flat Imports to Modules

After importing resources flat (`azurerm_network_security_group.res-0`, `res-1`, etc.) and achieving a **zero-change** plan, refactor repeated resource types into single-instance modules invoked with `for_each` maps and `moved {}` blocks — without destroying or changing anything in Azure.

```mermaid
flowchart LR
  A["Flat import<br/>(res-0, res-1)<br/>0-change plan"] --> B["Generate moved.tf +<br/>tfvars map"]
  B --> C["Wire module with<br/>for_each = var.<map>"]
  C --> D["Plan gate:<br/>moves ONLY,<br/>0 add/change/destroy"]
  D --> E["Apply on main<br/>(updates state addresses)"]
  E --> F["Follow-up PR:<br/>delete moved.tf"]
```

## Prerequisites

- The stack is already at a **zero-change** baseline (`scripts/check-plan.sh --dir stacks/prod/<stack> --fail-on-change` exits `0`).
- You have a rules JSON file mapping the Terraform type to its target module (see `scripts/tests/fixtures/rules.json` for an example).

## Steps

1. **Export current state JSON to a temporary path outside git:**
   ```bash
   terraform -chdir=stacks/prod/<stack> show -json > /tmp/<stack>-state.json
   ```

2. **Generate `moved.tf` and a tfvars map:**
   ```bash
   scripts/gen-moved-and-tfvars.py \
     --state-json /tmp/<stack>-state.json \
     --rules path/to/rules.json \
     --moved-out stacks/prod/<stack>/moved.tf \
     --tfvars-out /tmp/<stack>-generated.auto.tfvars.json \
     --strip-suffix=-prod
   ```
   Review every generated logical key (for example `web`, `api`, `app_01`). Keys must be **stable** and never based on list indexes.

3. **Replace flat resource blocks with the module call:**
   For example, in `stacks/prod/network/main.tf`:
   ```hcl
   module "nsg" {
     source   = "../../../modules/nsg"
     for_each = var.nsgs
     ...
   }
   ```
   Merge the generated map entries from `/tmp/<stack>-generated.auto.tfvars.json` into the stack's `terraform.tfvars` (and keep `terraform.tfvars.example` updated with placeholder equivalents).

4. **Delete the temporary state JSON** so no sensitive state attributes remain on disk:
   ```bash
   rm -f /tmp/<stack>-state.json /tmp/<stack>-generated.auto.tfvars.json
   ```

5. **Verify the zero-change gate:**
   ```bash
   terraform -chdir=stacks/prod/<stack> fmt -recursive
   terraform -chdir=stacks/prod/<stack> validate
   scripts/check-plan.sh --dir stacks/prod/<stack> --fail-on-change
   ```
   Confirm the plan output lists **only** `# ... has moved to ...` operations with:
   - `0 to add`
   - `0 to change`
   - `0 to destroy`
   If any attribute shows a diff, adjust the `var.<map>` entry or module default until the diff disappears (see [../troubleshooting.md](../troubleshooting.md)).

6. **Merge via PR** (with `TF_ENFORCE_NO_CHANGES=true`), let `terraform.yml` apply the address moves on `main`.

7. **Clean up `moved.tf`:**
   Once all environments/states have applied the move, remove the completed `moved {}` blocks in a follow-up PR.
