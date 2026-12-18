# ds-data-architecture

> One shared reference on the data for the GCoM Digital Service.

It is a working draft, there to help people build, not to enforce. The concept model sheets stay the review copy for C40; this repo is the working copy they feed into.

Once GitHub Pages is enabled and the first deployment succeeds, the map will be available at [open-earth-foundation.github.io/ds-data-architecture](https://open-earth-foundation.github.io/ds-data-architecture/), rebuilt on every push to `main`.

## Layers

Each folder answers one question. Read them in this order.

| Layer | Answers | Folder |
|---|---|---|
| Concepts | What is each thing, and how do the things relate? | `concepts/` |
| Taxonomies | Which values can a field take, and how do lists map to each other? | `taxonomies/` |
| Expectations | What must hold: how values are worked out, what the data allows, what moves between apps, what the app does? | `expectations/` |
| Contracts | What does one app hand to another, and what does the receiving app use it for? | `contracts/` |
| Schema | What is stored, and how does it link? The logical model: Reference data, Audit, GHGI and System and identity | `schema/` |
| System map | Where does data come from, and how does it flow between the apps? | `site/system.c4` |

Each folder has a short README saying what it is for, and a template explaining every field and how to add one. `conventions.md` says how things are named and written everywhere. `site/` draws the map and the schema diagram, and holds everything needed to build them.

## Local setup

Everything to build the site lives in `site/`. Use Node.js 24, then:

```sh
cd site
npm ci
npm run dev       # the map, updating as you save
npm run preview   # the whole site, schema diagram included, at http://localhost:8000
```

The build validates the map and writes the site to `site/dist/`: the map at `index.html`, the schema diagrams at `erd/` (Reference data), `erd/audit/` (the audit blueprint), `erd/ghgi/` (GHGI), and `erd/system/` (System and identity). See [site setup](site/README.md#publishing) for the one-time GitHub Pages configuration.

## Workflow

1. Review the concept model sheets with C40 (see Sources).
2. Bring the reviewed domain across by hand: concepts to `concepts/`, expectations to `expectations/`, lists to `taxonomies/`.
3. Update the contracts to match.
4. Redraw the map (see `site/README.md`).

Nothing goes in without a source. What is still open stays on the sheets.

## Sources

The concept model sheets are the review copy, one per domain, in the [concept model folder](https://drive.google.com/drive/folders/1Z6J3csGFBplJoELrbw0mnsQt2LPcDDOy):

| Sheet | Covers |
|---|---|
| [GHGI](https://docs.google.com/spreadsheets/d/1zUcZP5hZU4vXNzvcT3VjTmV8XKCCr5Zh7Uj6QahoqQ4) | The inventory |
| [CRVA](https://docs.google.com/spreadsheets/d/1aoMihI_uyDggfKYkyvcfYQbWBGtWZYnuVGXjWpBcrig) | The climate risk and vulnerability assessment |
| [Report](https://docs.google.com/spreadsheets/d/15uSrkx-EcQRHuoRawPkAT4IKPjGuuEkX8TWBY6p0OeU) | Reporting, and the GHGI to Report contract |
| [Reference Data](https://docs.google.com/spreadsheets/d/1IbDa_xubSQ5ZVEv03uYKFJqN7imTnktrh9IZuPBB6G0) | Shared context: places, periods, population |
| [System and Identity](https://docs.google.com/spreadsheets/d/1AKkOpxrPylPeOG3nzrpz3PMaHhSxMSxg5D9APJf0Y60) | Users, roles and access |
| [Audit](https://docs.google.com/spreadsheets/d/1nKV0vrj5JH2s5ZHLQlv5rwVcv-i3S8RKxmycHoTybGE) | Versions, sources and changes |

## Open decisions

Open decisions live on the source sheets, in each sheet's Open questions tab. This repo shows the structure; it doesn't resolve them. On the map, anything dashed is a proposal or still to confirm.
