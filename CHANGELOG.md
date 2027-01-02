# Changelog
## 0.5.0 — 2027-01-02
- Add searchable city manager and drag reordering; support up to eight foreground clocks with adaptive two-column landscape and scroll fallback.
- Add optional solar phase indicators, DST-aware signed time differences and approximate local-date sunrise/sunset. Cache daily solar events per city.
- Add optional seconds to the foreground local and remote clocks.
- Add four configurable Clocks widget slots when local time is hidden, plus optional day/night and offset labels.
- Add custom automatic day/night start hours to all three widgets, including intervals spanning midnight.
- Retain previous city IDs, widget kinds, intent field names, local signing and geographic map data.
- Add numerical reference checks and Swift tests for sunrise/sunset, polar and DST days, offsets, widget city count and custom schedules. Bump 0.5.0 / build 6.

## 0.4.1 — 2027-01-02
- Add Melbourne, Athens, Rome, Miami, Denver, Chicago and San Diego to the shared city catalogue and all editable widget city/marker selections.
- Keep existing Paris and Singapore entries and all existing city IDs/defaults. Catalogue now contains 20 cities.
- Sort foreground city picker alphabetically without reordering selected clocks.
- Validate widget catalogue parity and January/July timezone offsets.
- Preserve signing setup and all v0.4 widget appearances; version 0.4.1 / build 5.

## 0.4.0 — 2027-01-02
- Improve StandBy and Home Screen daylight readability with higher-contrast map colours, stronger coastlines/ocean tint and heavier, size-aware clock typography.
- Add Automatic, Red, White, Amber and Cyan colour options to all three widgets. Automatic uses local 07:00–19:00 white and red otherwise.
- Support system-tinted widget styles with neutral, distinguishable opacity levels.
- Add per-widget intensity controls, with independent map and clock intensities in the combined widget.
- Add configurable city marker selection and legend option in Daylight.
- Retain all three widget kinds and the existing Clocks city/time-format intent fields. Map and Daylight now use App Intent configuration; existing static widgets may need to be re-added.
- Preserve local signing configuration, .gitignore, foreground profiles and offline solar/map data.
- Add widget profile and marker selection tests; bump version/build to 0.4.0 / 4.

## 0.3.0 — 2027-01-02
- Move team and bundle ID configuration to optional Git-ignored local xcconfig; include a safe helper to migrate existing Xcode signing settings.
- Preserve the supplied Xcode/Swift .gitignore and append local signing and Python cache rules.
- Add map-only Daylight and configurable Clocks widgets, with small/medium Home Screen families. Preserve the existing combined widget kind and add medium support.
- Add independent per-widget city and time format configuration via App Intents, without App Groups.
- Add left/right/map-only landscape layout settings in the app.
- Add widget snapshot/city selection and signing helper tests.
- Bump version/build to 0.3.0 / 3. Geographic data and solar calculations are unchanged.

## 0.2.0 — 2027-01-02
- Larger, bolder clock rows and improved contrast for night viewing.
- Separate clock and map intensity for red night and cool-colour daylight profiles.
- Automatic profile selection using adjustable local start hours (red night remains the default).
- Optional map markers, coastline outlines and legend.
- Optional five-minute, three-point display shift.
- Migrate the v0.1 intensity preference for an in-place app upgrade.
- Shared base bundle identifier for both targets; version 0.2.0 / build 2.
- Unchanged geographic data, solar equations and fixed systemSmall widget behavior.
- Added profile schedule and display shift tests.

## 0.1.0 — 2026-12-31
- Initial native app and systemSmall WidgetKit extension.
- Public-domain offline world land polygons and solar altitude rendering.
- Configurable foreground clock, red-only display, optional civil twilight.
- Fixed StandBy widget with requested one-minute timeline snapshots.
- Foundation core tests, portable Xcode project and build instructions.
