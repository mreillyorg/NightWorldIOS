# NightWorld v0.1.0
An offline, red-on-black world daylight clock for iPhone, inspired by the *function* of a bedside world map clock. An original interface, with no Apple artwork or private APIs.

## What is included
- Native SwiftUI bedside app: rotate the phone to landscape for a wide equirectangular world map and a column of clocks. Also supports portrait.
- Live solar illumination (geometric daylight, optional civil twilight, darkness beyond civil twilight), calculated locally every five seconds while foregrounded. Night is dark red; brighter red denotes daylight. Tiny dots mark selected cities. A softened red palette and adjustable display intensity are designed for nighttime.
- Local 24-hour or 12-hour time, up to four of 13 offline cities, local date and relative day offsets, timezones and DST via Foundation. Defaults: Brisbane, London, New York, Los Angeles.
- Settings for city selection, time format, twilight, display intensity and keeping the screen awake while the app is active. The brightness slider changes view intensity, not hardware brightness.
- Native WidgetKit `systemSmall` map widget: predictable timeline with one-minute requested entries, local time plus London, New York and Los Angeles. Brisbane is also marked on the map. Widget is intentionally fixed in v0.1; app settings aren't shared because App Groups are not required.
- Both targets use an identical bundled public-domain Natural Earth map. No runtime dependencies, web calls, paid entitlements, location permission or accounts. App and widget use separate standard sandboxes.
- Shared Foundation-only Swift core, independently runnable XCTest tests using Swift Package Manager.
- Checked-in Xcode project and shared scheme, app icon, project generator (optional), documentation.

## Getting started on your M4 MacBook Air
1. Install a current Xcode release from Apple that supports the software on your iPhone. The project's deployment target is iOS 17.0 (not a requirement to downgrade or install an old SDK). Open Xcode once, install components, and download iOS Simulator support if you want it.
2. Unzip the archive into a regular development folder. Open **NightWorld.xcodeproj**, not Package.swift, for the iOS app. No XcodeGen or CocoaPods is required.
3. In Xcode > Settings > Accounts, add your Apple Account. In the project navigator select the blue NightWorld project, then the **NightWorld** app target > Signing & Capabilities. Choose your Personal Team and enable Automatically manage signing.
4. Repeat for **NightWorldWidgets**. If the bundle identifiers are already taken, set a unique reverse-DNS ID for the app (for example `org.yourname.nightworld`) and its extension (exactly the app ID plus `.widget`). Use the same team on both targets. No paid capability is necessary in this design.
5. First choose an iPhone simulator and Product > Run (⌘R). For a physical iPhone, connect via USB, unlock, trust the Mac and select the iPhone as the run destination. Enable Developer Mode on iPhone in Settings > Privacy & Security when prompted, restart and confirm. Build and run the NightWorld scheme. If iOS asks you to trust your development profile, follow the device prompt.
6. Personal Team/free signing typically requires reinstalling/rebuilding after seven days; the app/widget may stop opening or updating when the provisioning profile expires. Check Apple's latest signing conditions. An Apple Developer Program subscription is not required for this local development workflow, although physical-device signing and OS support must be tested.

## Use the app
Open NightWorld, rotate the iPhone to landscape (turn off rotation lock), and place it on a charger if desired. Tap the gear for settings. Keep screen awake only applies while the app is active; this is not a lock-screen replacement. The app cannot turn on StandBy by itself. Turn off Keep screen awake if you want normal auto-lock. Long-duration display may consume power or cause OLED wear; lower display intensity and avoid unnecessary continuous use.

## Use the actual StandBy widget
1. After running the app at least once, enable StandBy in iPhone Settings.
2. Connect the iPhone to power, lock it and place it horizontally.
3. Swipe to the widgets page, touch and hold one of the widget stacks, authenticate if requested, and tap +. Search for **NightWorld Map** under NightWorld. Add the small widget and disable unwanted Smart Rotate / Widget Suggestions on that stack if available.
4. In dark conditions iOS may apply its own red/accented tint and change display brightness. Exact behavior depends on the OS and hardware. The widget also works on an ordinary Home Screen.
5. A single third-party widget cannot occupy the full width of Apple's built-in full-screen StandBy clock page. The system supplies two small widget stacks. The full-screen app is the alternative, but requires being foregrounded and unlocked.

**Refresh behavior:** WidgetKit controls when it renders entries. We request one-minute snapshots over a rolling two-hour horizon, but iOS may coalesce or defer updates. The widget map and its displayed clocks are from the same entry and can lag current time; it is not a guaranteed minute-accurate live bedside clock. The foreground app is the live alternative. StandBy refresh is system-managed, even though it has a distinct refresh budget. If practical testing shows this schedule is too aggressive, increase the interval and keep the map-only widget distinct from time displays in v0.2.
All widget clocks use fixed 24-hour time; the main clock uses the device time zone. The fixed widget settings do not follow app changes.

## Build and test
From Terminal in the extracted NightWorld folder:

```bash
# Foundation-only Swift core tests (Mac; no phone required)
swift test
# Project structure and targets
xcodebuild -list -project NightWorld.xcodeproj
# Simulator compile without provisioning (install simulator support first)
xcodebuild -project NightWorld.xcodeproj -scheme NightWorld \
  -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

The XCTest cases cover equinox/solstice declination, subsolar and antipodal altitude, antimeridian splitting, polar day/night, interval/altitude agreement, timezones and relative dates. Open `Package.swift` separately in Xcode to use the Swift package test scheme. The app project scheme is for building and running the app and embedded widget.
For actual device acceptance, see [TESTING.md](TESTING.md).

## Solar and map details
The calculations use Julian date, solar mean anomaly, corrected apparent ecliptic longitude, obliquity, declination and equation of time (NOAA/Meeus-style approximation). The subsolar longitude is based on UTC and the equation of time. The solar altitude is derived from a spherical Earth dot product. For each latitude band the renderer computes the longitude intervals above geometric solar altitude 0° and, optionally, −6° to display civil twilight. This produces a continuous map through the antimeridian and correct seasonal polar day/night. It does not model local terrain, weather, atmospheric refraction or apparent sunrise at −0.833°; it is a visualization, not a navigation or precise sunrise calculator. Bands are sampled at a resolution appropriate to the display. Map data are public domain (see [attribution](Resources/ATTRIBUTION.md)).

## Git
The archive is a clean Git-ready working tree (not an initialized repository). No personal signing details, build products or user-specific Xcode state are included. To create your repository:
```bash
git init -b main
git add .
git commit -m "Initial NightWorld v0.1.0"
git tag -a v0.1.0 -m "NightWorld v0.1.0"
```
No license has been selected for the original code; choose one if publishing the project. Natural Earth data remains public domain. The optional `Tools/generate_project.py` regenerates the project and shared scheme without external dependencies; running it overwrites project-file edits, including signing choices, so use only if intentionally regenerating.

## Validation status
This archive was constructed in a Linux environment without Swift, Xcode, the iOS SDK, Simulator or an iPhone. The Xcode project and Swift source have **not** been compiled, launched, signed, or tested on iOS (including the reported iOS 27.3.1 build). The tests are included but not executed in Swift here. The map JSON, project references, scheme, plist, asset catalog, ZIP and an independent Python implementation of the solar formulas are checked by the supplied validation script. Actual WidgetKit timeline cadence, StandBy tint, rendering, layout, personal signing, idle timer and installation must be verified on your Mac/iPhone. Any Xcode errors should be reported with their full logs.

## References
- Apple WidgetKit refresh: https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date
- Apple personal-device setup: https://developer.apple.com/documentation/xcode/running-your-app-in-simulator-or-on-a-device
- NOAA solar calculation details: https://gml.noaa.gov/grad/solcalc/calcdetails.html
- Natural Earth terms: https://www.naturalearthdata.com/about/terms-of-use/
