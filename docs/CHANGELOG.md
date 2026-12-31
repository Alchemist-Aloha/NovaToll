# Changelog

All notable changes to Nova Toll, newest first. The section for a version is
published as its GitHub release notes, so write entries for people who use the
app. Add new entries under **Unreleased**.

## [Unreleased]

## [1.0.0] - 2026-12-31

### Added

- Show your location on the map as a blue dot, using the button in the top-left
  corner. It is approximate, stays on your device, and pauses when the map is
  off screen.
- Mark the chosen entry and exit with large A and B pins above the other ramps,
  including on saved and cross-highway trips.

### Changed

- Refresh the look of the app in light and dark themes.
- Opening a trip keeps the whole route visible above the price. Pull the sheet
  up for the full estimate.
- Keep the map at a steady size while the trip sheet moves.
- Make dragging the trip sheet and zooming the map smoother.

### Fixed

- Restore I-66 outside-the-Beltway prices, and the cross-highway totals that
  include them, after the operator changed its price format.

### Internal

- Reorganize the source by layer and tidy the documentation.
- Retry Android builds in CI when a download fails.
- Publish release notes from this changelog.
- Update geolocator 14.2.0, http 1.7.0, material_ui 1.14.0, Android Gradle
  Plugin 9.5.3, Kotlin 2.5.0, Gradle 9.9.3, Vue 3.5.47, Vite 8.4.2,
  plugin-vue 6.1.1 and the GitHub Actions versions.

## [0.4.0] - 2026-12-02

### Added

- Undo after deleting a saved trip.

### Changed

- Make **Save this trip** the main action on an estimate.
- Clarify the entry and exit labels, the **Clear trip** icon and the alignment
  of segment prices.
- Show route problems next to **Calculate this trip**.

### Fixed

- Correct help text that mentioned an option that does not exist.

### Internal

- Move to Flutter 3.50.1 and material_ui, Android Gradle Plugin 9.5.1, Kotlin
  2.4.21 and Gradle 9.9.0.
- Add an introductory video to the website.

## [0.3.0] - 2026-10-15

### Changed

- Show the app version and updated links in **Sources and coverage**.

## [0.2.0] - 2026-10-15

### Added

- Launch the project website.
- License the project under MIT and credit VDOT for the map artwork.

### Internal

- Tighten type checks when reading operator and saved data.

## [0.1.0] - 2026-10-15

### Added

- Initial release: toll estimates for the I-495, I-95 and I-395 Express Lanes
  and I-66 inside and outside the Beltway, including trips across highways.
- Choose ramps on a map or from a list, with an optional nearby-entry
  suggestion.
- Save trips on the device and refresh estimates automatically.

[Unreleased]: https://github.com/Alchemist-Aloha/NovaToll/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/Alchemist-Aloha/NovaToll/compare/v0.4.0...v1.0.0
[0.4.0]: https://github.com/Alchemist-Aloha/NovaToll/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/Alchemist-Aloha/NovaToll/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/Alchemist-Aloha/NovaToll/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/Alchemist-Aloha/NovaToll/commits/v0.1.0
