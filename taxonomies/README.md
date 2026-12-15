# Taxonomies

> The shared lists of values every app picks from, one file per list, and how lists map to each other.

A field that picks from a list, such as fuel type, points to a taxonomy here, so every app uses the same values.

| File | What it is |
|---|---|
| `template.yaml` | How to write a taxonomy and a mapping |
| `dimensions.csv` | Every taxonomy, one row each. Not yet added |
| `<id>.csv` | The values of one taxonomy, such as `fuel-type.csv`, or a mapping between two lists, such as `gpc-to-crf.csv`. None yet |

To add one, add a row to `dimensions.csv` and a values file, following `template.yaml`.
