# Architecture

Nova Toll is a single-package Flutter app targeting Android. Code under `lib/`
is grouped by layer; imports always use `package:nova_toll/...`.

```text
lib/
├── main.dart              Entry point: runApp
├── app.dart               NovaTollApp (MaterialApp, theme mode)
├── core/
│   ├── geo_point.dart     Latitude/longitude record
│   └── formatting.dart    Road names, money and Eastern-time formatting
├── data/
│   └── pricing.dart       PricingService: catalogs, operator adapters, quotes
├── state/
│   └── planner_controller.dart  ChangeNotifier owning route selection, async
│                                requests, saved trips, GPS and refresh
├── theme/
│   ├── brand.dart         Brand tokens and NovaPalette theme extension
│   └── app_theme.dart     Light and dark ThemeData
├── screens/               Full-page views (planner shell, map, manual, saved)
└── widgets/               Reusable UI (route map, estimate, sheets, notices)
```

## Data flow

1. `PlannerPage` creates one `PlannerController`, which owns all mutable
   planner state and notifies listeners on change.
2. Screens read the controller and call its methods; they keep only local UI
   state such as sheet extent or scroll position.
3. The controller calls `PricingService`, which loads the bundled catalogs and
   requests prices from the operators. Stale asynchronous responses are
   discarded by the controller.
4. Saved trips persist through `shared_preferences`. GPS coordinates are used
   on the device only and are never sent to toll services. The map dot streams
   positions only while the map is on screen, through its own `ValueNotifier`.

`PricingService` takes an injectable HTTP client, so tests use fixture clients
instead of the network.

## Map rendering

Sheet drags, pinches and GPS updates must not rebuild the page. Per-frame values
(sheet extent, map transform, location) are listenables consumed by the smallest
widget that needs them. Markers are painted by a `Flow` at constant screen size.
The location dot is placed by a best-fit transform of the artwork, corrected by
nearby ramps and a few OpenStreetMap landmarks, so it is approximate.

## Assets

| Path | Bundled | Contents |
| --- | --- | --- |
| `assets/data/` | yes | Operator catalogs and ramp inventories (JSON) |
| `assets/images/` | yes | Supplied map artwork |
| `assets/fonts/` | yes (as fonts) | DM Sans and Manrope |
| `assets/provenance.json` | no | Source and treatment of bundled media |
| `docs/images/` | no | README and showcase screenshots |

Only folders listed in `pubspec.yaml` ship in the APK, so keep documentation
media out of `assets/data/` and `assets/images/`.

## Tests

`test/` mirrors `lib/`: `test/data/` for pricing and catalogs, `test/state/` for
the controller, `test/widgets/` for components, and `test/app_test.dart` for
end-to-end flows through `NovaTollApp`. `tool/` holds opt-in live probes and
preview renderers that `flutter test` does not run by default.
