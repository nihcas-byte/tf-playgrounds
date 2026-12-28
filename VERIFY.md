# Offline Verification Report (`VERIFY.md`)

**Date:** 2026-12-23
**Environment:** Local Linux VM (no Azure credentials, no `terraform apply`, no `terraform import`, no `az login`)
**Provider resolved offline (`init -backend=false`):** `hashicorp/azurerm v4.81.0`

## Tool Versions

| Tool | Version | Source |
| --- | --- | --- |
| Terraform | `v1.9.8` | Installed into `~/.local/bin/terraform` |
| TFLint | `v0.53.0` (+ `tflint-ruleset-azurerm v0.27.0`) | Installed into `~/.local/bin/tflint` |
| Checkov | `3.2.257` | Installed into `~/.local/checkov-venv/bin/checkov` |
| ShellCheck | `0.9.0` | Installed via `apt-get` (`/usr/bin/shellcheck`) |
| pytest | `9.2.0` (Python `3.12.3`) | Preinstalled (`/opt/pipx/bin/pytest`) |
| actionlint | `1.7.4` | Installed into `~/.local/bin/actionlint` |
| `terraform-docs` | N/A | Not installed |
| `markdownlint-cli2` | N/A | Not installed |

## Verification Results

| Check | Scope | Status | Details |
| --- | --- | --- | --- |
| `terraform fmt -check -recursive -diff .` | Entire repo | **PASS** | Initial run reformatted alignment in `bootstrap/main.tf` and three module `variables.tf` files; re-check passed cleanly. |
| `terraform init -backend=false` + `terraform validate` | `bootstrap/` | **PASS** | `Success! The configuration is valid.` |
| `terraform init -backend=false` + `terraform validate` | `modules/nsg` | **PASS** | `Success! The configuration is valid.` |
| `terraform init -backend=false` + `terraform validate` | `modules/storage-account` | **PASS** | `Success! The configuration is valid.` (after fixing `permanent_delete_enabled`). |
| `terraform init -backend=false` + `terraform validate` | `modules/linux-virtual-machine` | **PASS** | `Success! The configuration is valid.` |
| `terraform init -backend=false` + `terraform validate` | `modules/linux-web-app` | **PASS** | `Success! The configuration is valid.` |
| `terraform init -backend=false` + `terraform validate` | `stacks/prod/shared` | **PASS** | `Success! The configuration is valid.` |
| `terraform init -backend=false` + `terraform validate` | `stacks/prod/network` | **PASS** | `Success! The configuration is valid.` |
| `terraform init -backend=false` + `terraform validate` | `stacks/prod/compute` | **PASS** | `Success! The configuration is valid.` |
| `terraform init -backend=false` + `terraform validate` | `stacks/prod/paas` | **PASS** | `Success! The configuration is valid.` |
| `terraform test` (`mock_provider "azurerm"`, plan-only) | `modules/nsg` | **PASS** | `2 passed, 0 failed.` |
| `terraform test` (`mock_provider "azurerm"`, plan-only) | `modules/storage-account` | **PASS** | `2 passed, 0 failed.` (after fixing null-safe ternary validations). |
| `terraform test` (`mock_provider "azurerm"`, plan-only) | `modules/linux-virtual-machine` | **PASS** | `2 passed, 0 failed.` |
| `terraform test` (`mock_provider "azurerm"`, plan-only) | `modules/linux-web-app` | **PASS** | `2 passed, 0 failed.` (after fixing `serverFarms` resource ID casing). |
| `tflint --config=.tflint.hcl --format compact` | `bootstrap/`, all 4 modules, all 4 stacks | **PASS** | 0 errors, 0 warnings across all 9 directories. |
| `checkov --config-file .checkov.yaml --directory bootstrap` | `bootstrap/` | **PASS** | `Passed checks: 21, Failed checks: 0, Skipped checks: 0` (after hardening `local_user_enabled = false` and `allow_extension_operations = false`, and documenting `CKV2_AZURE_21` in `.checkov.yaml`). |
| `checkov --config-file .checkov.yaml --soft-fail` | Full repo (`.`) | **SOFT-FAIL (expected in brownfield mode)** | `Passed checks: 53, Failed checks: 33, Skipped checks: 0`. Failures are on module/stack resources awaiting Phase 3/4 hardening or live `tfvars` (e.g., App Service auth/logging/Azure Files, Key Vault firewall/private endpoint, Firewall policy/DenyIntelMode, Storage network rules/SAS expiration policy, App Service Plan zone redundancy/min instances, and Checkov static evaluation of `for_each` module variables). Matches `.github/workflows/terraform.yml` which runs Checkov with `--soft-fail`. |
| `shellcheck scripts/*.sh` | All 4 bash scripts | **PASS** | 0 issues reported. |
| `bash -n scripts/*.sh` | All 4 bash scripts | **PASS** | All syntax checks clean. |
| `pytest scripts/tests -v` | Python helper script tests | **PASS** | `3 passed in 0.02s`. |
| `--help` smoke check | All 6 scripts under `scripts/` | **PASS** | All exited `0`. |
| `actionlint -ignore 'label "tf-(plan|apply)" is unknown' .github/workflows/*.yml` | All 3 GitHub Actions workflows | **PASS** | 0 workflow syntax or expression issues. |
| Hard-rule regex audit (`-auto-approve`, `\bcount\s*=`) | `*.tf`, `*.yml`, `*.yaml` | **PASS** | Zero occurrences found. |
| `terraform-docs` | Module README generation | **NOT RUN** | `terraform-docs` is not installed in this VM; module READMEs were authored manually in exact `terraform-docs` format with `<!-- BEGIN_TF_DOCS -->` markers. |
| `markdownlint-cli2` | `**/*.md` | **NOT RUN** | `markdownlint-cli2` is not installed locally in this VM (configured to run via `npx` in `.github/workflows/ci-static.yml`). |
| `terraform init` (remote backend) / `plan` / `apply` / `import` | Azure live environment | **NOT RUN** | Intentionally prohibited: no Azure subscription access and offline verification only. |

## Issues Found & Fixed During Verification

1. **Alignment formatting:** `terraform fmt -recursive` adjusted alignment in `bootstrap/main.tf`, `modules/linux-virtual-machine/variables.tf`, `modules/linux-web-app/variables.tf`, and `modules/storage-account/variables.tf`.
2. **`azurerm` 4.x schema argument name:** Replaced unsupported `permanent_delete_allowed` with `permanent_delete_enabled` inside `azurerm_storage_account.blob_properties.delete_retention_policy` in `modules/storage-account/main.tf` (confirmed via `terraform providers schema -json`).
3. **Terraform validation short-circuiting:** Replaced non-short-circuiting `== null || ...` expressions with ternary guards (`== null ? true : ...`) in `modules/storage-account/variables.tf` and `bootstrap/variables.tf`.
4. **Azure resource ID casing:** Updated `serverfarms` to `serverFarms` in `modules/linux-web-app/tests/basic.tftest.hcl`, `modules/linux-web-app/examples/basic/main.tf`, `stacks/prod/paas/imports.tf.example`, and `stacks/prod/paas/README.md`.
5. **Checkov hardening (`bootstrap/`):** Added `local_user_enabled = false` on `azurerm_storage_account.tfstate` (`CKV_AZURE_244`) and `allow_extension_operations = false` on `azurerm_linux_virtual_machine.runner` (`CKV_AZURE_50`). Updated `.checkov.yaml` to scan `.` (avoiding duplicate entries) and documented `CKV2_AZURE_21` alongside `CKV_AZURE_33`.
6. **Test CLI arg syntax:** Changed `["--strip-suffix", "-prod"]` to `["--strip-suffix=-prod"]` in `scripts/tests/test_gen_moved_and_tfvars.py` so Python `argparse` treats `-prod` as a value rather than a flag.
7. **Custom runner labels in `actionlint`:** Configured `-ignore 'label "tf-(plan|apply)" is unknown'` in `Makefile`, `.github/workflows/ci-static.yml`, and `.pre-commit-config.yaml`.
