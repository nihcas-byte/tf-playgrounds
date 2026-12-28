## Summary

Describe the infrastructure change, affected stack(s), and migration wave (if applicable).

## Affected Area

- [ ] `bootstrap/`
- [ ] `modules/` (`nsg`, `storage-account`, `linux-virtual-machine`, `linux-web-app`)
- [ ] `stacks/prod/shared`
- [ ] `stacks/prod/network`
- [ ] `stacks/prod/compute`
- [ ] `stacks/prod/paas`
- [ ] `scripts/` or `.github/`
- [ ] `docs/`

## Plan-Reviewed Checklist

- [ ] I reviewed the full GitHub Actions `terraform plan` output (and job summary) for every affected stack.
- [ ] There are **no unexpected deletes or forced replacements** (or they are explicitly approved below).
- [ ] During brownfield import or module refactoring waves, the plan reports **zero changes** (`0 to add, 0 to change, 0 to destroy`).
- [ ] No real secrets, access keys, state files, or `.tfplan` files are committed.
- [ ] `for_each` over stable logical keys is used (no `count`, no list-index resource keys, no `-auto-approve`).
- [ ] `docs/` and module `README.md` match any changed variables, outputs, or file paths.
- [ ] Any Checkov finding or `ignore_changes` addition is documented in the PR (and `docs/ASSUMPTIONS.md` if applicable).

## Rollback Plan

Describe how to revert safely if the apply fails or causes unexpected impact (for example, revert PR or restore blob version via `docs/runbooks/recover-state.md`).
