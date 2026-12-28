#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: inventory.sh [options]

Collect read-only Azure Resource Graph inventory for a subscription into JSON files:
  - <out-dir>/resources.json
  - <out-dir>/resource_groups.json
  - <out-dir>/role_assignments.json

Queries are paged in batches of 1000 rows using skip tokens.

Options:
  -s, --subscription ID   Azure subscription ID (defaults to $ARM_SUBSCRIPTION_ID)
  -o, --out-dir DIR       Output directory (default: inventory)
  -p, --page-size N       Resource Graph page size (default: 1000, max: 1000)
  -h, --help              Show this help and exit

Prerequisites:
  - Azure CLI with the resource-graph extension installed (`az extension add -n resource-graph`)
  - jq
  - Read-only RBAC permission (`Reader`) on the target subscription
EOF
}

SUBSCRIPTION_ID="${ARM_SUBSCRIPTION_ID:-}"
OUT_DIR="inventory"
PAGE_SIZE=1000

while [[ $# -gt 0 ]]; do
  case "$1" in
    -s|--subscription)
      SUBSCRIPTION_ID="${2:?Missing value for $1}"
      shift 2
      ;;
    -o|--out-dir)
      OUT_DIR="${2:?Missing value for $1}"
      shift 2
      ;;
    -p|--page-size)
      PAGE_SIZE="${2:?Missing value for $1}"
      shift 2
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

if [[ -z "${SUBSCRIPTION_ID}" ]]; then
  echo "Error: Provide --subscription <id> or export ARM_SUBSCRIPTION_ID." >&2
  exit 1
fi

for cmd in az jq; do
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    echo "Error: Required tool '${cmd}' is not installed." >&2
    exit 1
  fi
done

mkdir -p "${OUT_DIR}"

run_paged_query() {
  local query="$1"
  local output_file="$2"
  local skip_token=""
  local tmp_merged
  tmp_merged="$(mktemp)"
  printf '[]\n' > "${tmp_merged}"

  while true; do
    local response
    if [[ -n "${skip_token}" ]]; then
      response="$(az graph query \
        --subscriptions "${SUBSCRIPTION_ID}" \
        --first "${PAGE_SIZE}" \
        --skip-token "${skip_token}" \
        --graph-query "${query}" \
        --output json)"
    else
      response="$(az graph query \
        --subscriptions "${SUBSCRIPTION_ID}" \
        --first "${PAGE_SIZE}" \
        --graph-query "${query}" \
        --output json)"
    fi

    local next_merged
    next_merged="$(mktemp)"
    jq -s '.[0] + (.[1].data // [])' "${tmp_merged}" <(printf '%s' "${response}") > "${next_merged}"
    mv "${next_merged}" "${tmp_merged}"

    skip_token="$(jq -r '.skip_token // empty' <<< "${response}")"
    if [[ -z "${skip_token}" ]]; then
      break
    fi
  done

  mv "${tmp_merged}" "${output_file}"
  echo "Wrote $(jq 'length' "${output_file}") records to ${output_file}"
}

echo "Collecting resources for subscription ${SUBSCRIPTION_ID}..."
run_paged_query \
  "resources | project id, name, type, resourceGroup, location, subscriptionId, tags, properties" \
  "${OUT_DIR}/resources.json"

echo "Collecting resource groups..."
run_paged_query \
  "resourcecontainers | where type == 'microsoft.resources/subscriptions/resourcegroups' | project id, name, type, location, subscriptionId, tags, properties" \
  "${OUT_DIR}/resource_groups.json"

echo "Collecting role assignments..."
run_paged_query \
  "authorizationresources | where type == 'microsoft.authorization/roleassignments' | project id, name, type, subscriptionId, properties" \
  "${OUT_DIR}/role_assignments.json"

echo "Inventory complete."
