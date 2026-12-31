# Repository Guidelines

## Project Structure & Module Organization

This Flutter application targets Android. `lib/` is layered (see `docs/architecture.md`): `main.dart` starts the app, `app.dart` builds `MaterialApp`, `core/` holds formatting helpers, `data/pricing.dart` owns catalogs and operator adapters, `state/planner_controller.dart` owns route selection, asynchronous requests, saved trips, GPS, and refresh lifecycle, `theme/` holds brand tokens and `ThemeData`, `screens/` holds full-page views, and `widgets/` holds reusable UI. Import with `package:nova_toll/...` (enforced by `always_use_package_imports`).

`assets/data/` (catalogs), `assets/images/` (map) and `assets/fonts/` ship in the APK; keep documentation media in `docs/images/`. `test/` mirrors `lib/`; `tool/` holds opt-in network probes and preview generators. `docs/` records architecture, builds, coverage and operator investigations (index: `docs/README.md`). Preserve `reference/nova-toll/` as the original website snapshot; its design system (`DESIGN.md`) is the source for `lib/theme/`. Android configuration lives in `android/`; Linux and web runners support development previews. `site/` is the Vue showcase.

## Build, Test, and Development Commands

Use Flutter 3.50 with Dart satisfying `pubspec.yaml` (`^3.13.5`) and an Android SDK.

- `flutter pub get`: install dependencies.
- `flutter run -d <android-device-id>`: launch locally.
- `dart format lib test tool`: format Dart sources (CI fails on unformatted code).
- `flutter analyze`: run static analysis and configured Flutter lints.
- `flutter test`: run the default test suite.
- `flutter test test/data/pricing_test.dart`: run focused pricing tests.
- `flutter build apk --release --split-per-abi`: produce three ABI-specific APKs in `build/app/outputs/flutter-apk/`.

## Coding Style & Naming Conventions

Follow `dart format`, two-space indentation, and `flutter_lints` from `analysis_options.yaml`. Use `snake_case.dart` filenames, `UpperCamelCase` types, `lowerCamelCase` members, and leading underscores for private declarations. Reuse the existing controller, service, and widget boundaries rather than introducing parallel state owners.

## Testing Guidelines

Use `flutter_test`, descriptive behavior-based test names, and `*_test.dart` files. Add focused regression tests for pricing, stale asynchronous responses, persistence, or gestures when those behaviors change. Use fixture HTTP clients for deterministic tests. No numeric coverage threshold is configured.

Run `flutter test tool/live_i66_probe_test.dart` explicitly for live operator checks. Run `flutter test tool/render_mobile_previews_test.dart` for layout previews in `output/mobile-preview/`; these do not replace physical-device checks.

## Commit & Pull Request Guidelines

Use concise imperative commit subjects (for example, `Keep map scale fixed when the trip sheet moves`) and keep changes focused. The CI workflow checks formatting, analysis and tests on every pull request; the Android APKs workflow builds signed APKs on `main` and version tags. Pull requests should explain behavior changes, link relevant issues, report validation, and include screenshots for visible UI changes.

## Changelog & Releases

`docs/CHANGELOG.md` is the record of all changes and the source of release notes. Every change must update it:

- Add an entry under `## [Unreleased]` in the same commit as the change, including fixes, dependency updates, CI, and website work. A change is not finished without one.
- Group entries under `Added`, `Changed`, `Fixed`, `Removed`, or `Internal`. Describe what users notice in plain language; put work they cannot see under `Internal`.
- Amend an existing unreleased entry instead of adding a second one for the same feature. Do not rewrite released sections except to correct mistakes.

To release, bump `version` in `pubspec.yaml`, rename `Unreleased` to `## [X.Y.Z] - YYYY-MM-DD`, add a new empty `## [Unreleased]` above it, and update the comparison links at the bottom. Check the text with `tool/release_notes.sh vX.Y.Z`, then push the `vX.Y.Z` tag. CI publishes that section as the release notes and fails if it is missing. Do not write or generate release notes separately; if a release is created on GitHub by hand, paste the output of that script.

## Security & Configuration

Never treat missing toll components as free travel or transmit GPS coordinates to toll services. Release APKs use the private keystore at `/home/likun/flutter_keys/novatoll.jks`, configured through the ignored `android/key.properties` file with alias `upload`. Keep that file, its passwords, and the keystore out of version control; back them up securely. Release builds must use this private signing configuration.
