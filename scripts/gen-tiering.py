#!/usr/bin/env python3
"""Convert Azure Resource Graph inventory JSON into inventory/tiering.csv.

Read-only helper: does not contact Azure.
"""

from __future__ import annotations

import argparse
import csv
import json
import re
from pathlib import Path
from typing import Any

# Regexes for platform-managed resources that should not be imported directly.
VMSS_INSTANCE_NIC_RE = re.compile(
    r"/providers/Microsoft\.Compute/virtualMachineScaleSets/.+/virtualMachines/.+/networkInterfaces/",
    re.IGNORECASE,
)
VMSS_INSTANCE_DISK_RE = re.compile(
    r"/providers/Microsoft\.Compute/disks/.+_OsDisk_\d+_[0-9a-f]{20,}$",
    re.IGNORECASE,
)
PLATFORM_RG_PREFIXES = ("mc_",)
PLATFORM_RG_NAMES = {"networkwatcherrg", "defaultresourcegroup-eus", "visualstudiocollections"}

# Mapping of Azure Resource Manager types (lowercased) to (layer, stack).
TYPE_LAYER_MAP: dict[str, tuple[str, str]] = {
    "microsoft.resources/subscriptions/resourcegroups": ("shared", "stacks/prod/shared"),
    "microsoft.operationalinsights/workspaces": ("shared", "stacks/prod/shared"),
    "microsoft.keyvault/vaults": ("shared", "stacks/prod/shared"),
    "microsoft.authorization/roleassignments": ("shared", "stacks/prod/shared"),
    "microsoft.network/virtualnetworks": ("network", "stacks/prod/network"),
    "microsoft.network/networksecuritygroups": ("network", "stacks/prod/network"),
    "microsoft.network/routetables": ("network", "stacks/prod/network"),
    "microsoft.network/publicipaddresses": ("network", "stacks/prod/network"),
    "microsoft.network/azurefirewalls": ("network", "stacks/prod/network"),
    "microsoft.network/firewallpolicies": ("network", "stacks/prod/network"),
    "microsoft.network/privateendpoints": ("network", "stacks/prod/network"),
    "microsoft.compute/virtualmachines": ("compute", "stacks/prod/compute"),
    "microsoft.compute/disks": ("compute", "stacks/prod/compute"),
    "microsoft.compute/availabilitysets": ("compute", "stacks/prod/compute"),
    "microsoft.network/networkinterfaces": ("compute", "stacks/prod/compute"),
    "microsoft.web/serverfarms": ("paas", "stacks/prod/paas"),
    "microsoft.web/sites": ("paas", "stacks/prod/paas"),
    "microsoft.storage/storageaccounts": ("paas", "stacks/prod/paas"),
    "microsoft.dbforpostgresql/flexibleservers": ("paas", "stacks/prod/paas"),
    "microsoft.sql/servers": ("paas", "stacks/prod/paas"),
}


def extract_resource_group(item: dict[str, Any]) -> str:
    """Return lowercased resource group name from a Resource Graph item."""
    rg = item.get("resourceGroup")
    if isinstance(rg, str) and rg:
        return rg.lower()
    if str(item.get("type", "")).lower() == "microsoft.resources/subscriptions/resourcegroups":
        return str(item.get("name", "")).lower()
    rid = str(item.get("id", ""))
    match = re.search(r"/resourcegroups/([^/]+)", rid, re.IGNORECASE)
    return match.group(1).lower() if match else ""


def should_skip(item: dict[str, Any]) -> bool:
    """Return True if the resource is platform-managed and should be skipped."""
    rg = extract_resource_group(item)
    if rg in PLATFORM_RG_NAMES or any(rg.startswith(p) for p in PLATFORM_RG_PREFIXES):
        return True

    rid = str(item.get("id", ""))
    rtype = str(item.get("type", "")).lower()
    props = item.get("properties") if isinstance(item.get("properties"), dict) else {}

    # Skip Network Watcher resources regardless of RG name.
    if rtype == "microsoft.network/networkwatchers":
        return True

    # Skip VMSS instance NICs and auto-created instance disks.
    if VMSS_INSTANCE_NIC_RE.search(rid):
        return True
    if rtype == "microsoft.compute/disks":
        managed_by = str(props.get("managedBy", ""))
        if "/virtualmachinescalesets/" in managed_by.lower() or VMSS_INSTANCE_DISK_RE.search(rid):
            return True
    if rtype == "microsoft.network/networkinterfaces":
        vm_ref = props.get("virtualMachine")
        vm_id = str(vm_ref.get("id", "")) if isinstance(vm_ref, dict) else ""
        if "/virtualmachinescalesets/" in vm_id.lower():
            return True

    return False


def classify_resource(item: dict[str, Any], stack_prefix: str) -> dict[str, str]:
    """Classify one Azure Resource Graph item into a tiering CSV row."""
    rid = str(item.get("id", "")).strip()
    rtype = str(item.get("type", "")).lower().strip()

    if should_skip(item):
        return {
            "id": rid,
            "layer": "platform",
            "stack": "",
            "action": "skip",
        }

    if rtype in TYPE_LAYER_MAP:
        layer, default_stack = TYPE_LAYER_MAP[rtype]
        stack = default_stack.replace("stacks/prod", stack_prefix.rstrip("/"), 1)
        action = "import"
    else:
        layer = "unclassified"
        stack = ""
        action = "later"

    return {
        "id": rid,
        "layer": layer,
        "stack": stack,
        "action": action,
    }


def load_items(paths: list[Path]) -> list[dict[str, Any]]:
    """Load and concatenate JSON arrays from inventory files."""
    items: list[dict[str, Any]] = []
    for path in paths:
        if not path.exists():
            continue
        with path.open("r", encoding="utf-8") as fh:
            data = json.load(fh)
        if isinstance(data, list):
            items.extend(x for x in data if isinstance(x, dict) and x.get("id"))
        elif isinstance(data, dict) and isinstance(data.get("data"), list):
            items.extend(x for x in data["data"] if isinstance(x, dict) and x.get("id"))
    return items


def build_tiering_rows(items: list[dict[str, Any]], stack_prefix: str) -> list[dict[str, str]]:
    """Deduplicate by lowercased resource ID, classify, and return sorted rows."""
    seen: set[str] = set()
    rows: list[dict[str, str]] = []
    for item in items:
        rid = str(item.get("id", "")).strip()
        key = rid.lower()
        if not key or key in seen:
            continue
        seen.add(key)
        rows.append(classify_resource(item, stack_prefix=stack_prefix))
    rows.sort(key=lambda r: (r["action"], r["layer"], r["id"].lower()))
    return rows


def write_csv(rows: list[dict[str, str]], output_path: Path) -> None:
    """Write tiering rows to CSV with the canonical header."""
    output_path.parent.mkdir(parents=True, exist_ok=True)
    fieldnames = ["id", "layer", "stack", "action"]
    with output_path.open("w", encoding="utf-8", newline="") as fh:
        writer = csv.DictWriter(fh, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Generate inventory/tiering.csv from Azure Resource Graph JSON exports.",
    )
    parser.add_argument(
        "--inventory-dir",
        type=Path,
        default=Path("inventory"),
        help="Directory containing resources.json, resource_groups.json, and role_assignments.json.",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("inventory/tiering.csv"),
        help="Output CSV path (default: inventory/tiering.csv).",
    )
    parser.add_argument(
        "--stack-prefix",
        default="stacks/prod",
        help="Stack path prefix used in the stack column (default: stacks/prod).",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    input_files = [
        args.inventory_dir / "resource_groups.json",
        args.inventory_dir / "resources.json",
        args.inventory_dir / "role_assignments.json",
    ]
    items = load_items(input_files)
    rows = build_tiering_rows(items, stack_prefix=args.stack_prefix)
    write_csv(rows, args.output)
    print(f"Wrote {len(rows)} rows to {args.output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
