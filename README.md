# NightWorld v0.5.0
An offline, red-on-black world daylight clock for iPhone, inspired by the *function* of a bedside world map clock. An original interface, with no Apple artwork or private APIs.

## What is included
- Native SwiftUI bedside app: rotate to landscape for a wide equirectangular world map. Choose clocks on the left, on the right, or a map-only layout. Also supports portrait.
- Live solar illumination (geometric daylight, optional civil twilight, darkness beyond civil twilight), calculated locally every five seconds while foregrounded. Night is dark red; brighter red denotes daylight. Tiny dots mark selected cities. A brighter red clock and clearer coastline outlines improve bedside readability. The original solar calculation and map data are unchanged.
- Local 24-hour or 12-hour time, optional foreground seconds, up to eight of 20 offline cities, local date and relative day offsets, timezones and DST via Foundation. Defaults: Brisbane, London, New York, Los Angeles.
- A searchable city manager with drag-to-reorder selected clocks; adaptive two-column layout for five or more landscape cities, with scrolling for smaller screens or optional additional details.
- Optional per-city daylight/twilight/night indicators, actual UTC-offset differences, and approximate sunrise and sunset times for each city's local date.
- Independent map and clock intensity settings for the red night and cool-colour daylight profiles, optional scheduled switching (default 07:00–19:00 daylight), configurable coastline outlines, markers, legend and small periodic pixel shifting. Intensity changes rendered content, not hardware brightness. Existing v0.1 saved city, time format, twilight, keep-awake and intensity preferences are retained when upgrading the same installed bundle ID; the old intensity is used for both night sliders unless already configured.
- Three high-contrast widgets: combined map and world clocks, Daylight map with optional city markers, and Clocks (local plus three cities or four selected cities, 12/24-hour time, optional phase/offset labels). Each supports small and medium Home Screen sizes, per-widget colour, intensity and custom automatic start hours, and system-tinted rendering for StandBy. All widgets use App Intents for configuration without App Groups.
- Both targets use an identical bundled public-domain Natural Earth map. No runtime dependencies, web calls, paid entitlements, location permission or accounts. App and widget use separate standard sandboxes.
- Shared Foundation-only Swift core, independently runnable XCTest tests using Swift Package Manager.
- Checked-in Xcode project and shared scheme, app icon, optional local signing config, signing migration helper, project generator, and documentation.

## Getting started on your M4 MacBook Air
1. Install a current Xcode release from Apple that supports the software on your iPhone. The project's deployment target is iOS 17.0 (not a requirement to downgrade or install an old SDK). Open Xcode once, install components, and download iOS Simulator support if you want it.
2. Unzip the archive into a regular development folder. Open **NightWorld.xcodeproj**, not Package.swift, for the iOS app. No XcodeGen or CocoaPods is required.
3. In Xcode > Settings > Accounts, add your Apple Account if needed. Configure signing in the local file as described below, rather than selecting the team separately on both targets.
4. Choose an iPhone simulator and Product > Run (⌘R). For a physical iPhone, connect via USB, unlock, trust the Mac and select it as the run destination. Enable Developer Mode if prompted. Build and run the NightWorld scheme.
5. Personal Team signing has an expiration; you may need to rebuild periodically. No paid entitlement or App Group is required by the supplied project design.

## Signing setup (introduced in v0.3.0)

Xcode reads the tracked `Config/Build.xcconfig` for both project configurations. It optionally includes the untracked `Config/Signing.xcconfig`. The local file controls the team, base app ID and widget suffix. Both targets inherit the same team, and the extension ID is constructed from the app ID and suffix.

### Upgrade from a working v0.1/v0.2 project (recommended)

**Do this before overwriting the working Xcode project**, and keep a backup or Git commit.

1. Unzip v0.5.0 into a separate folder. Open Terminal in the newly extracted NightWorld folder.
2. Run the following command, replacing the path with the location of your existing, successfully signed project:

```bash
python3 Tools/setup_signing.py --from-project "/path/to/old/NightWorld.xcodeproj"
```

The helper queries Xcode's resolved device build settings for both targets and both configurations. It imports one consistent Team ID and both existing bundle identifiers into the local file. If Xcode reports conflicting teams or identifiers, the helper stops; use manual setup below. It refuses to overwrite an existing local config.

3. Confirm `Config/Signing.xcconfig` exists. To upgrade your existing Git working tree, copy the new files into it, including the updated hidden `.gitignore`, and copy this generated local config into the existing project's `Config` directory. Preserve `.git`; don't delete the installed app. Alternatively, open the new project directly.
4. In Xcode, check Build Settings for both targets. Both should resolve the same **Development Team** and the widget's **Product Bundle Identifier** must start with the app bundle identifier plus a dot. Run on your iPhone. The same app ID and signing identity are important to retain the installed app and preferences.

### Manual setup for a new installation or migration

Either copy the example or use the helper:

```bash
cp Config/Signing.example.xcconfig Config/Signing.xcconfig
```

Edit the local file (or run the command below instead), using the actual Team ID and existing app ID. The default widget suffix is `.widget`. For an existing installation with a different suffix, use its exact existing suffix (including the leading dot).

```bash
python3 Tools/setup_signing.py --team YOURTEAMID --bundle-id org.yourname.nightworld
```

The placeholder YOURTEAMID must be replaced with the actual 10-character identifier, not the team display name. Find the effective ID in the older project's Development Team build setting, or use the automatic import. Optional `--widget-id` accepts the old full widget identifier.

**Use the local file for future changes.** Do not select a new team or change bundle IDs directly in the Signing & Capabilities UI, which can write overriding values into the tracked project file. If target/project build settings contain an explicit Development Team override from manual edits, remove that override so the xcconfig value is inherited. Check the Levels view in Build Settings to identify any override. Do not commit personal signing settings in the project.

### Subsequent version upgrades

The ZIP never includes `Config/Signing.xcconfig`. The project generator does not create or replace it. Keep this file in your existing checkout when copying in new release files, and copy it separately only if moving into a fresh checkout. Do not use a copying operation that deletes destination-only files. You shouldn't need to relink your team on every update, although expired profiles or account changes may still require Xcode attention.

## Upgrade from v0.3–v0.4.1

If your existing checkout is already signed using `Config/Signing.xcconfig`, no migration is necessary. Back up or commit your working tree, extract v0.5.0, copy the new tracked files over it (including the new Core file, generated Xcode project and hidden files), and **keep the existing local Signing.xcconfig and .git directory**. The archive contains no local signing file, so do not delete destination-only files. Run on your iPhone with the same app ID and team, and leave the prior installed app in place if you want to retain preferences.

All three widget kinds and prior intent field names are retained. Newly added settings have defaults. If widget options do not update, edit or re-add the affected widget after launching the new app. Verify existing city, colour and intensity choices after any widget reconfiguration. Your foreground city IDs and original order are preserved.

## Use the app
Open NightWorld, rotate the iPhone to landscape (turn off rotation lock), and place it on a charger if desired. Tap the gear for settings. Red night is the default, so upgrades don't unexpectedly turn bright blue during the day. Pick **Daylight** to preview the cool-colour palette, or **Automatic** to switch at your chosen local hours (including schedules spanning midnight). Adjust the four sliders independently from 10% to 100%. The map settings toggle civil twilight, city dots, coastlines and legend without changing the solar mathematics. In Landscape layout select clocks left, clocks right or map only; portrait remains unchanged. The gear remains available in every layout. When enabled, the foreground content moves in a bounded three-point pattern every five minutes; this is a small mitigation, not protection from OLED wear. Keep screen awake only applies while the app is active; this is not a lock-screen replacement. The app cannot turn on StandBy by itself. Turn off Keep screen awake if you want normal auto-lock. Long-duration display may consume power or cause OLED wear; lower display intensity and avoid unnecessary continuous use.

## Advanced world clocks (v0.5.0)

Open the gear → **Cities → Manage world clocks**. Search by city name or time-zone identifier; tap + to add up to eight cities. The Selected section reflects display order. Tap Edit, then drag the reorder handles, or swipe to remove. Default selection and earlier saved preferences remain unchanged. More than four city clocks use a two-column landscape grid; the panel scrolls if necessary. Portrait uses a scrolling list, and the map-only landscape layout is unchanged.

In the Clock section, enable or disable the following individually:

| Setting | Meaning |
|---|---|
| Show seconds | Applies to foreground local and city clocks. The foreground timeline requests one-second updates; the map is sampled at five seconds. Widgets do not display seconds. |
| City day/night indicators | Sun, horizon or moon symbols for geometric daylight (altitude ≥ 0°), civil twilight (−6° to 0°) and night (below −6°). |
| Time differences | Signed difference between each city and the device time zone's UTC offset at that instant, including DST and fractional hours. The existing relative calendar-day marker is separate. |
| Sunrise and sunset | Approximate apparent sunrise ↑ and sunset ↓ for each selected city's **own local date and time zone**. Cached by date and city; shown in the app only to avoid overcrowding widgets. |

Day/night indicators and offset labels default on; sunrise/sunset and seconds default off. Switch them off for a minimal bedside display. A 5–8 city grid with all details may need vertical scrolling on smaller screens.

## City catalogue

Auckland, Athens, Brisbane, Cape Town, Chicago, Denver, Dubai, Honolulu, London, Los Angeles, Melbourne, Miami, Mumbai, New York, Paris, Rome, San Diego, Singapore, Sydney and Tokyo.

All 20 are available in the app and editable widget city/marker lists. Geographic positions are approximate city-centre coordinates; actual clocks use the platform's IANA time-zone data. Existing city IDs and catalogue defaults are unchanged. The combined Map widget still shows its fixed original cities.

## StandBy and Home Screen widgets

After running the app once, enable StandBy in iPhone Settings. Connect the iPhone to power, lock it and place it horizontally on its side. On the widget page, touch and hold a widget stack, authenticate if prompted and tap +.

| Widget | Display | Settings via Edit Widget |
|---|---|---|
| NightWorld Map | Daylight map and clocks | Colour, independent clock and map intensity, automatic schedule, city markers on/off. Fixed cities and 24-hour time. |
| NightWorld Daylight | Daylight, twilight and night map | Colour, map intensity, automatic schedule, up to four optional city markers, legend on/off. |
| NightWorld Clocks | Local clock plus three selected cities, or four selected cities | Colour, clock intensity, schedule, city choices, Show local clock, 12/24-hour time, optional day/night indicators and time differences. |

Recommended for StandBy: Daylight in one stack and Clocks in the other. Disable Smart Rotate / Widget Suggestions if desired. All three have small and medium Home Screen widgets; the StandBy widget page uses small widgets.

### Colours and intensity

- **Automatic** (default): high-contrast white from 07:00 to 19:00 local device time, red outside that interval. Choose **Automatic day begins** and **Automatic night begins** in Edit Widget to customise each widget's start hours separately. The interval can cross midnight; identical hours keep the red palette. These controls do not affect fixed Red/White/Amber/Cyan selections or the foreground app.
- **Red**, **White**, **Amber**, **Cyan**: fixed hue in full-colour rendering.
- **Intensity**: 100%, 75%, 50%, 25% or 10%, independently per widget. The combined widget has separate map and clocks settings. Start at 100% for daylight testing.
- Widgets now use brighter land, stronger coastlines, distinct ocean illumination and larger/bolder clock text. The map marker halo improves visibility on both bright and dark land.
- For Daylight, turn City markers on, then select the locations (default Brisbane, London, New York and Los Angeles). Choose None for an unused marker. Duplicates are omitted. Turn the legend off for a simpler map.
- In system-tinted rendering (vibrant or accented), the widget uses neutral high-contrast content with distinct opacity levels instead of the chosen hue. iOS controls the final tint, including red in StandBy Night Mode. Test the display in both daylight and darkness. The intensity setting changes rendered content, not actual hardware display brightness.

To configure a particular widget, touch and hold it and choose Edit Widget. On Clocks, turn off **Show local clock** to activate the fourth city slot; choose None to hide any unused slots. Duplicate cities appear once. The first three choices remain in their chosen order in either mode. Offsets are relative to the actual device time zone even if Local is hidden. Optional daylight indicators and time difference labels are independently configurable. If options don't appear on an existing Map or Daylight widget, remove it and add it again. Each widget has independent settings; foreground app settings are unaffected.

**Refresh behavior:** WidgetKit controls actual render timing. Combined and Clocks request minute snapshots over two hours; Daylight requests 10-minute snapshots over six hours. Automatic palette transitions follow the entry date and device local time, so switching can be delayed by the OS. System tint changes may occur separately. The foreground app requests updates every five seconds, or one second with Show seconds enabled. The OS may still throttle foreground updates.

## Build and test
From Terminal in the extracted NightWorld folder:

```bash
# Foundation-only Swift core tests (Mac; no phone required)
swift test
# Signing helper tests and portable project checks
python3 -B -m unittest discover -s Tools -p 'test_*.py'
python3 Tools/validate.py
# Project structure and targets
xcodebuild -list -project NightWorld.xcodeproj
# Simulator compile without provisioning (install simulator support first)
xcodebuild -project NightWorld.xcodeproj -scheme NightWorld \
  -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

The XCTest cases cover equinox/solstice declination, subsolar and antipodal altitude, antimeridian splitting, polar day/night, interval/altitude agreement, timezones and relative dates, automatic profile schedules, bounded pixel shifting, widget snapshot alignment, widget city selection, widget palette transitions, intensity levels, expanded city catalogue with seasonal time zone offsets, solar phase, approximate sunrise/sunset, seconds formatting, four-city widget and custom widget schedule logic. Open `Package.swift` separately in Xcode to use the Swift package test scheme. The app project scheme is for building and running the app and embedded widget.
For actual device acceptance, see [TESTING.md](TESTING.md).

## Solar and map details
The calculations use Julian date, solar mean anomaly, corrected apparent ecliptic longitude, obliquity, declination and equation of time (NOAA/Meeus-style approximation). The subsolar longitude is based on UTC and the equation of time. The solar altitude is derived from a spherical Earth dot product. For each latitude band the renderer computes the longitude intervals above geometric solar altitude 0° and, optionally, −6° to display civil twilight. This produces a continuous map through the antimeridian and correct seasonal polar day/night. The map does not model weather or terrain and uses geometric day/night (0°), separate from the sunrise/sunset event calculation. Bands are sampled at a resolution appropriate to the display.

Sunrise/sunset estimates use the conventional apparent horizon at −0.833° (solar centre, combined apparent-horizon correction). The algorithm samples the existing solar altitude model within the city's actual local calendar-day interval, brackets crossings and bisects them. DST days can be 23/25 hours; date and time-zone handling follow Foundation. Very brief grazing events at extreme latitudes may be missed by the five-minute initial sampling. It reports sunrise only, sunset only, sun always above/below horizon, or both crossings, as applicable. Display values are approximate, rounded down to the formatted minute by the system formatter, not observation or navigation-grade predictions. Actual events depend on refraction, terrain, observer elevation and weather. This intentionally does not change the map's solar terminator. Map data are public domain (see [attribution](Resources/ATTRIBUTION.md)).

## Git
The archive is a clean Git-ready working tree (not an initialized repository). No personal signing details, build products or user-specific Xcode state are included. To create your repository:
```bash
git init -b main
git add .
git commit -m "NightWorld v0.5.0"
git tag -a v0.5.0 -m "NightWorld v0.5.0"
```
No license has been selected for the original code; choose one if publishing the project. Natural Earth data remains public domain. The optional `Tools/generate_project.py` regenerates the project and shared scheme without external dependencies; running it overwrites project-file edits, but leaves the ignored local signing configuration alone. Your supplied .gitignore is preserved with local signing and Python cache exclusions appended.

## Validation status
v0.3 ran successfully and its widgets appeared in StandBy on your iPhone. v0.4.0 also worked on your iPhone. This v0.5.0 archive was updated in a Linux environment without Swift, Xcode, the iOS SDK, Simulator or an iPhone. The new Swift source and project have **not** been compiled, launched, signed, or tested on iOS (including your iOS 27.3.1 device). Swift tests are included but not executed here. The Python signing tests use mocked Xcode output; actual signing resolution remains to be tested on your Mac. The map JSON, project references, scheme, plist, asset catalog, ZIP and an independent Python implementation of the solar formulas and event timing across the 20 cities and DST/polar cases are checked by the supplied validation script. Actual WidgetKit timeline cadence, StandBy tint, rendering, layout, personal signing, idle timer and installation must be verified on your Mac/iPhone. Any Xcode errors should be reported with their full logs.

## References
- Apple build configuration files: https://developer.apple.com/documentation/xcode/adding-a-build-configuration-file-to-your-project
- Apple configurable widgets: https://developer.apple.com/documentation/widgetkit/making-a-configurable-widget
- Apple widget rendering modes: https://developer.apple.com/documentation/widgetkit/widgetrenderingmode
- Apple WidgetKit refresh: https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date
- Apple personal-device setup: https://developer.apple.com/documentation/xcode/running-your-app-in-simulator-or-on-a-device
- NOAA solar calculation details: https://gml.noaa.gov/grad/solcalc/calcdetails.html
- Natural Earth terms: https://www.naturalearthdata.com/about/terms-of-use/
