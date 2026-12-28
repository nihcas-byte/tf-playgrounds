#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: check-plan.sh --dir STACK_DIR [options] [-- <extra terraform plan args>]

Run `terraform plan -detailed-exitcode` and translate exit codes:
  0  No changes (infrastructure matches configuration)
  1  Error (plan failed)
  2  Changes detected (non-empty diff)

Options:
  -d, --dir DIR         Stack directory to plan (default: .)
  -o, --out FILE        Optional path to save the plan file (e.g. tfplan)
  -l, --lock-timeout T  State lock timeout (default: 5m)
      --fail-on-change  Exit 2 when changes are detected (for zero-change / drift gates)
  -h, --help            Show this help and exit
EOF
}

STACK_DIR="."
PLAN_OUT=""
LOCK_TIMEOUT="5m"
FAIL_ON_CHANGE=false
EXTRA_ARGS=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    -d|--dir)
      STACK_DIR="${2:?Missing value for $1}"
      shift 2
      ;;
    -o|--out)
      PLAN_OUT="${2:?Missing value for $1}"
      shift 2
      ;;
    -l|--lock-timeout)
      LOCK_TIMEOUT="${2:?Missing value for $1}"
      shift 2
      ;;
    --fail-on-change)
      FAIL_ON_CHANGE=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --)
      shift
      EXTRA_ARGS=("$@")
      break
      ;;
    *)
      echo "Error: Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

plan_args=(-chdir="${STACK_DIR}" plan -input=false -no-color -lock-timeout="${LOCK_TIMEOUT}" -detailed-exitcode)
if [[ -n "${PLAN_OUT}" ]]; then
  plan_args+=(-out="${PLAN_OUT}")
fi
if [[ ${#EXTRA_ARGS[@]} -gt 0 ]]; then
  plan_args+=("${EXTRA_ARGS[@]}")
fi

set +e
terraform "${plan_args[@]}"
rc=$?
set -e

case "${rc}" in
  0)
    echo "[check-plan] EXIT 0: No changes. Infrastructure matches Terraform configuration."
    exit 0
    ;;
  1)
    echo "[check-plan] EXIT 1: Terraform plan failed with an error." >&2
    exit 1
    ;;
  2)
    echo "[check-plan] EXIT 2: Changes detected in Terraform plan."
    if [[ "${FAIL_ON_CHANGE}" == "true" ]]; then
      echo "[check-plan] Failing because --fail-on-change is enabled." >&2
      exit 2
    fi
    exit 0
    ;;
  *)
    echo "[check-plan] Unexpected exit code from terraform plan: ${rc}" >&2
    exit "${rc}"
    ;;
esac
