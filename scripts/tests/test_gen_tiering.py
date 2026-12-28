"""Unit tests for scripts/gen-tiering.py."""

from __future__ import annotations

import csv
import importlib.util
from pathlib import Path

SCRIPTS_DIR = Path(__file__).resolve().parent.parent
FIXTURES_DIR = Path(__file__).resolve().parent / "fixtures"


def load_module(filename: str, module_name: str):
    spec = importlib.util.spec_from_file_location(module_name, SCRIPTS_DIR / filename)
    assert spec and spec.loader
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


gen_tiering = load_module("gen-tiering.py", "gen_tiering")


def test_generates_tiering_csv_and_skips_platform_resources(tmp_path: Path) -> None:
    out_csv = tmp_path / "tiering.csv"
    rc = gen_tiering.main(
        [
            "--inventory-dir",
            str(FIXTURES_DIR),
            "--output",
            str(out_csv),
        ]
    )
    assert rc == 0

    with out_csv.open("r", encoding="utf-8", newline="") as fh:
        rows = list(csv.DictReader(fh))

    assert list(rows[0].keys()) == ["id", "layer", "stack", "action"]
    by_id = {row["id"]: row for row in rows}

    # Platform-managed groups and VMSS instances must be auto-skipped.
    assert by_id["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/MC_rg-aks_aks-prod_eastus2"]["action"] == "skip"
    assert by_id["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/NetworkWatcherRG"]["action"] == "skip"
    assert by_id["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/MC_rg-aks_aks-prod_eastus2/providers/Microsoft.Network/loadBalancers/kubernetes"]["action"] == "skip"
    assert by_id["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-prod-compute/providers/Microsoft.Network/networkInterfaces/nic-vmss-instance-0"]["action"] == "skip"
    assert by_id["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-prod-compute/providers/Microsoft.Compute/disks/vmss-app_OsDisk_1_0123456789abcdef0123456789abcdef"]["action"] == "skip"

    # Workload resources map to expected layers and stacks.
    vnet = by_id["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-prod-network/providers/Microsoft.Network/virtualNetworks/vnet-prod-hub"]
    assert vnet["action"] == "import"
    assert vnet["layer"] == "network"
    assert vnet["stack"] == "stacks/prod/network"

    vm = by_id["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-prod-compute/providers/Microsoft.Compute/virtualMachines/vm-prod-app-01"]
    assert vm["action"] == "import"
    assert vm["layer"] == "compute"
    assert vm["stack"] == "stacks/prod/compute"

    webapp = by_id["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-prod-paas/providers/Microsoft.Web/sites/app-portal-prod"]
    assert webapp["action"] == "import"
    assert webapp["layer"] == "paas"
    assert webapp["stack"] == "stacks/prod/paas"

    # Unknown resource types are deferred to `later`.
    custom = by_id["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-prod-misc/providers/Microsoft.Custom/widgets/widget-1"]
    assert custom["action"] == "later"
