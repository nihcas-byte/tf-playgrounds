#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: run-aztfexport.sh --mapping FILE --state-key KEY --out-dir DIR [options]

Wrapper around `aztfexport map` using an azurerm remote backend with Microsoft
Entra ID authentication and user-assigned Managed Identity (`ARM_USE_MSI=true`,
`ARM_CLIENT_ID`).

Options:
  -m, --mapping FILE          Path to aztfexportResourceMapping.json
  -k, --state-key KEY         State blob key (e.g. network.tfstate)
  -o, --out-dir DIR           Target stack directory (e.g. stacks/prod/network)
  -b, --backend-rg NAME       State storage resource group (default: rg-platform-tfstate)
  -a, --storage-account NAME  State storage account name (defaults to $TF_STATE_STORAGE_ACCOUNT)
  -c, --container NAME        State blob container name (default: tfstate)
      --append                Append into an existing Terraform directory (recommended)
      --hcl-only              Export HCL only without modifying remote state
      --non-interactive       Run aztfexport without interactive TUI
  -h, --help                  Show this help and exit

Required environment variables:
  ARM_SUBSCRIPTION_ID         Target Azure subscription ID
  ARM_TENANT_ID               Microsoft Entra tenant ID
  ARM_CLIENT_ID               User-assigned Managed Identity client ID
  ARM_USE_MSI=true            Enable managed identity authentication
EOF
}

MAPPING_FILE=""
STATE_KEY=""
OUT_DIR=""
BACKEND_RG="rg-platform-tfstate"
STORAGE_ACCOUNT="${TF_STATE_STORAGE_ACCOUNT:-}"
CONTAINER_NAME="tfstate"
APPEND_FLAG=""
HCL_ONLY_FLAG=""
NON_INTERACTIVE_FLAG=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    -m|--mapping)
      MAPPING_FILE="${2:?Missing value for $1}"
      shift 2
      ;;
    -k|--state-key)
      STATE_KEY="${2:?Missing value for $1}"
      shift 2
      ;;
    -o|--out-dir)
      OUT_DIR="${2:?Missing value for $1}"
      shift 2
      ;;
    -b|--backend-rg)
      BACKEND_RG="${2:?Missing value for $1}"
      shift 2
      ;;
    -a|--storage-account)
      STORAGE_ACCOUNT="${2:?Missing value for $1}"
      shift 2
      ;;
    -c|--container)
      CONTAINER_NAME="${2:?Missing value for $1}"
      shift 2
      ;;
    --append)
      APPEND_FLAG="--append"
      shift
      ;;
    --hcl-only)
      HCL_ONLY_FLAG="--hcl-only"
      shift
      ;;
    --non-interactive)
      NON_INTERACTIVE_FLAG="--non-interactive"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

for var_name in ARM_SUBSCRIPTION_ID ARM_TENANT_ID ARM_CLIENT_ID; do
  if [[ -z "${!var_name:-}" ]]; then
    echo "Error: Environment variable ${var_name} must be set." >&2
    exit 1
  fi
done

if [[ -z "${MAPPING_FILE}" || ! -f "${MAPPING_FILE}" ]]; then
  echo "Error: Valid --mapping file is required." >&2
  exit 1
fi

if [[ -z "${STATE_KEY}" || -z "${OUT_DIR}" || -z "${STORAGE_ACCOUNT}" ]]; then
  echo "Error: --state-key, --out-dir, and --storage-account (or TF_STATE_STORAGE_ACCOUNT) are required." >&2
  exit 1
fi

if ! command -v aztfexport >/dev/null 2>&1; then
  echo "Error: 'aztfexport' is not installed on PATH." >&2
  exit 1
fi

export ARM_USE_MSI=true
export ARM_USE_AZUREAD=true

args=(
  map
  --output-dir "${OUT_DIR}"
  --use-managed-identity-cred
  --use-azure-cli-cred=false
  --tenant-id "${ARM_TENANT_ID}"
  --client-id "${ARM_CLIENT_ID}"
  --subscription-id "${ARM_SUBSCRIPTION_ID}"
  --backend-type=azurerm
  --backend-config="resource_group_name=${BACKEND_RG}"
  --backend-config="storage_account_name=${STORAGE_ACCOUNT}"
  --backend-config="container_name=${CONTAINER_NAME}"
  --backend-config="key=${STATE_KEY}"
  --backend-config="use_azuread_auth=true"
  --backend-config="use_msi=true"
)

[[ -n "${APPEND_FLAG}" ]] && args+=("${APPEND_FLAG}")
[[ -n "${HCL_ONLY_FLAG}" ]] && args+=("${HCL_ONLY_FLAG}")
[[ -n "${NON_INTERACTIVE_FLAG}" ]] && args+=("${NON_INTERACTIVE_FLAG}")

args+=("${MAPPING_FILE}")

echo "Running aztfexport map into ${OUT_DIR} (state key: ${STATE_KEY})..."
exec aztfexport "${args[@]}"
