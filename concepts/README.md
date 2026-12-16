# Concepts

> What each thing in the DS is, in plain words, and how the things relate.

A concept file describes one domain: its concepts, the attributes that describe them, and their relationships to other concepts. It says what things are, not what must hold (that is `expectations/`) or how things are stored (`schema/`).

| File | What it is |
|---|---|
| `template.yaml` | How to write a concept file: every field, its sentence pattern and allowed values |
| `<domain>.yaml` | One domain's concepts, such as `ghgi.yaml`. Each comes in as its domain is reviewed |
| `audit.yaml` | Audit: where values come from (publisher, dataset, release, licence) and how a city's work changed (version, change). A shared pattern, not a domain. Draft, 15 Dec |
| `reference.yaml` | Reference data: locations, boundaries, indicator values and the values a city uses. Draft, 15 Dec |
| `ghgi.yaml` | GHGI: the inventory, its lines, activity data, notation keys and emissions, the parameters it uses, and the standards of published parameters and global warming potentials. Draft, 16 Dec |

The concept model sheets stay the review copy for C40, and open points stay there. To add a domain, copy the groups and the blank concept in `template.yaml` into `<domain>.yaml`.
