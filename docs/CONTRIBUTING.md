# Contributing

## Rules

1. **No direct edits to `main`.** All changes go through a pull request with passing `ci-static.yml`, passing `terraform.yml` plan, and `CODEOWNERS` approval.
2. **Never use `-auto-approve`, `count`, or list indexes as resource keys.** Use `for_each` over maps with stable logical keys.
3. **Never commit secrets, state, plans, or populated `.tfvars` files.** Use `*.example` templates with `<placeholders>`.
4. **Match docs to code.** Whenever you rename or add a file, variable, output, or resource label, update the corresponding `README.md` and docs in the same PR.
5. **Run offline checks before pushing.**

## Local Development Workflow

```bash
# Install pre-commit hooks (optional, recommended)
pre-commit install

# Format and run offline checks
make fmt
make fmt-check
make validate
make test
make lint
make checkov
make shellcheck
make pytest
make actionlint
```

## Module Conventions

- Each module manages **one** logical instance (primary resource label `this`).
- Callers iterate with `for_each` at the `module` block.
- Variables use `object` types with `optional()` attributes and `validation` blocks.
- No hard-coded names, locations, or subscription IDs.
- Always include `tags` passthrough, `examples/basic/`, `tests/basic.tftest.hcl` (`mock_provider "azurerm"`, `command = plan`), and a `terraform-docs`-formatted `README.md`.

## Commit & PR Hygiene

- Keep brownfield import PRs separate from refactoring PRs and hardening/feature PRs.
- Complete the checklist in `.github/pull_request_template.md`.
- Record new architectural decisions as a numbered file under `docs/adr/` and open assumptions/questions in `docs/ASSUMPTIONS.md`.
