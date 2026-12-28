# Makefile for offline validation, testing, linting, and documentation generation.
# None of the targets here contact Azure or run terraform apply / import.

SHELL := /usr/bin/env bash
.DEFAULT_GOAL := help

ROOT_DIRS := bootstrap modules/nsg modules/storage-account modules/linux-virtual-machine modules/linux-web-app stacks/prod/shared stacks/prod/network stacks/prod/compute stacks/prod/paas
MODULES   := modules/nsg modules/storage-account modules/linux-virtual-machine modules/linux-web-app
STACKS    := stacks/prod/shared stacks/prod/network stacks/prod/compute stacks/prod/paas

.PHONY: help fmt fmt-check validate test lint checkov shellcheck pytest actionlint docs verify-offline

help: ## Show this help message
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-16s %s\n", $$1, $$2}'

fmt: ## Format all Terraform files recursively
	terraform fmt -recursive .

fmt-check: ## Check Terraform formatting without modifying files
	terraform fmt -check -recursive -diff .

validate: ## Run terraform init -backend=false and validate for bootstrap, modules, and stacks
	@for dir in $(ROOT_DIRS); do \
		echo "==> Validating $$dir"; \
		terraform -chdir="$$dir" init -backend=false -input=false -no-color || exit 1; \
		terraform -chdir="$$dir" validate -no-color || exit 1; \
	done

test: ## Run terraform test (plan-only with mock_provider) for all modules
	@for dir in $(MODULES); do \
		echo "==> Testing $$dir"; \
		terraform -chdir="$$dir" init -backend=false -input=false -no-color || exit 1; \
		terraform -chdir="$$dir" test -no-color || exit 1; \
	done

lint: ## Run tflint recursively using .tflint.hcl
	tflint --init --config="$$(pwd)/.tflint.hcl"
	@for dir in $(ROOT_DIRS); do \
		echo "==> Linting $$dir"; \
		tflint --chdir="$$dir" --config="$$(pwd)/.tflint.hcl" || exit 1; \
	done

checkov: ## Run Checkov static security scan using .checkov.yaml
	checkov --config-file .checkov.yaml

shellcheck: ## Lint all bash scripts under scripts/
	shellcheck scripts/*.sh

pytest: ## Run pytest unit tests for Python helper scripts
	pytest scripts/tests

actionlint: ## Validate GitHub Actions workflows with actionlint
	actionlint -ignore 'label "tf-(plan|apply)" is unknown' .github/workflows/*.yml

docs: ## Regenerate module READMEs with terraform-docs
	@for dir in $(MODULES); do \
		echo "==> Generating docs for $$dir"; \
		terraform-docs -c .terraform-docs.yml "$$dir" || exit 1; \
	done

verify-offline: fmt-check validate test lint checkov shellcheck pytest actionlint ## Run all offline checks
