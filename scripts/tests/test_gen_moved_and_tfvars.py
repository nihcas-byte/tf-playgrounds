"""Unit tests for scripts/gen-moved-and-tfvars.py."""

from __future__ import annotations

import importlib.util
import json
from pathlib import Path

SCRIPTS_DIR = Path(__file__).resolve().parent.parent
FIXTURES_DIR = Path(__file__).resolve().parent / "fixtures"


def load_module(filename: str, module_name: str):
    spec = importlib.util.spec_from_file_location(module_name, SCRIPTS_DIR / filename)
    assert spec and spec.loader
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


gen_moved = load_module("gen-moved-and-tfvars.py", "gen_moved_and_tfvars")


def test_slugify_with_strip_suffix() -> None:
    assert gen_moved.slugify("nsg-web-prod", strip_suffixes=["-prod"]) == "nsg_web"
    assert gen_moved.slugify("My-App.01-PROD", strip_suffixes=["-prod"]) == "my_app_01"
    assert gen_moved.slugify("web") == "web"


def test_emits_moved_blocks_and_tfvars_with_dedup(tmp_path: Path) -> None:
    moved_out = tmp_path / "moved.tf"
    tfvars_out = tmp_path / "generated.auto.tfvars.json"

    rc = gen_moved.main(
        [
            "--state-json",
            str(FIXTURES_DIR / "terraform_show.json"),
            "--rules",
            str(FIXTURES_DIR / "rules.json"),
            "--moved-out",
            str(moved_out),
            "--tfvars-out",
            str(tfvars_out),
            "--strip-suffix=-prod",
        ]
    )
    assert rc == 0

    moved_hcl = moved_out.read_text(encoding="utf-8")
    assert 'from = azurerm_network_security_group.res-0' in moved_hcl
    assert 'to   = module.nsg["nsg_web"].azurerm_network_security_group.this' in moved_hcl
    assert 'to   = module.nsg["nsg_api"].azurerm_network_security_group.this' in moved_hcl
    # Duplicate resource name gets a stable numeric suffix rather than colliding.
    assert 'to   = module.nsg["nsg_api_2"].azurerm_network_security_group.this' in moved_hcl
    # Non-matching resource types are untouched.
    assert "azurerm_resource_group.network" not in moved_hcl

    tfvars = json.loads(tfvars_out.read_text(encoding="utf-8"))
    assert set(tfvars["nsgs"].keys()) == {"nsg_web", "nsg_api", "nsg_api_2"}
    assert tfvars["nsgs"]["nsg_web"]["name"] == "nsg-web-prod"
    assert tfvars["nsgs"]["nsg_web"]["tags"] == {"tier": "web"}
