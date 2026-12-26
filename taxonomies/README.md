# Taxonomies

> The shared lists of values every app picks from, one file per list, and how lists map to each other.

A field that picks from a list, such as fuel type, points to a taxonomy here, so every app uses the same values.

| File | What it is |
|---|---|
| `template.yaml` | How to write a taxonomy and a mapping |
| `dimensions.csv` | Every taxonomy, one row each |
| `shared/` | Lists more than one app uses, such as units, GPC reference numbers and the Audit lists |
| `ghgi/` | Lists only GHGI uses, such as notation keys and GWP sets |
| `crva/` | Lists only CRVA uses, such as risk components and hazard attributes |
| `system/` | Lists only System and identity uses, such as roles, permission actions and scope levels |

Each folder holds one values file per taxonomy, named after its id with underscores in place of hyphens (`fuel_type.csv` for `fuel-type`), and the mappings between lists, such as `gpc_to_crf.csv`. Underscores because dbt turns a file name into a table name. The ids inside the files keep their hyphens. Other apps get their own folder when their lists come in.

A list lives in the folder of the apps that use it, not the concept model that defines it: units are defined in GHGI but CRVA uses them too, so they are in `shared/`. When a second app starts using a list, it moves to `shared/`. `dimensions.csv` says where each list is (`file`) and who uses it (`used_by`).

To add one, add a row to `dimensions.csv` and a values file, following `template.yaml`.
