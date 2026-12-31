# Nova Toll documentation

| Document | What it covers |
| --- | --- |
| [Architecture](architecture.md) | Source layout, layers, data flow and assets |
| [Changelog](CHANGELOG.md) | All changes by version; source of release notes |
| [Android builds](android-builds.md) | CI workflows, signed APKs and releases |
| [Showcase site](showcase.md) | The Vue showcase in `site/` and its Pages deployment |
| [Map coverage](map-coverage.md) | Ramp inventory audit for the supplied map |
| [Cross-highway routing](cross-highway-routing.md) | Directed route rules between operators |
| [I-495 to I-95 diagnosis](i495-i95-diagnosis.md) | Investigation of a closed-component quote |
| [I-66 outside-Beltway investigation](i66-outside-investigation.md) | Ride66Express planner contract |

Investigations are dated snapshots of operator behavior, not live guarantees.
Raw evidence they cite under `output/` is produced locally by the probes in
`tool/` and is not committed (`output/` is ignored).

`images/` holds README and showcase screenshots, which are not bundled in the
app. `images/legacy-website/` holds screenshots of the original website kept in
`reference/nova-toll/`.
