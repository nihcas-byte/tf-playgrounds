# Inventory

This directory holds outputs from the discovery phase (Phase 1 in [migration-plan.md](../docs/migration-plan.md)).

## Files

| File | Committed? | Producer | Purpose |
| --- | --- | --- | --- |
| `tiering.csv` | Yes (template header committed; review before committing populated data) | `scripts/gen-tiering.py` | Master import plan mapping Azure resource IDs to `layer`, `stack`, and `action` (`import`, `skip`, `later`). |
| `resources.json` | No (gitignored) | `scripts/inventory.sh` | Paged Azure Resource Graph dump of resources in the subscription. |
| `resource_groups.json` | No (gitignored) | `scripts/inventory.sh` | Paged Azure Resource Graph dump of resource groups. |
| `role_assignments.json` | No (gitignored) | `scripts/inventory.sh` | Paged Azure Resource Graph / Azure CLI dump of RBAC role assignments. |
| `unmapped.txt` | No (gitignored) | `scripts/gen-imports.sh` | Resource IDs that `aztft` could not map to an `azurerm` resource type. |

## CSV Schema (`tiering.csv`)

```csv
id,layer,stack,action
```

- `id`: Full Azure Resource Manager resource ID.
- `layer`: Logical layer (`shared`, `network`, `compute`, `paas`, or `platform` for skipped resources).
- `stack`: Target stack path (for example `stacks/prod/network`).
- `action`: One of:
  - `import` — bring under Terraform management in this wave.
  - `skip` — platform-managed or ephemeral resource (for example `MC_*` AKS node resource groups, `NetworkWatcherRG`, VMSS instance NICs/disks).
  - `later` — valid candidate deferred to a subsequent wave.
