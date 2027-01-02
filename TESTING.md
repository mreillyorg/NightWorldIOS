# NightWorld v0.5.0 acceptance checklist

The boxes below are for local testing, not completed test results.

## Mac
- [ ] If upgrading from before v0.3, import the signing configuration with Tools/setup_signing.py before overwriting. If upgrading from v0.3, preserve the existing local signing file. Check that the local file contains the prior team, app ID and exact widget suffix.
- [ ] Check the generated project with local config missing (simulator), present (device), and with a custom suffix. Check both configurations' resolved settings with Xcode.
- [ ] Check `git check-ignore Config/Signing.xcconfig` succeeds; the example and shared config remain tracked. Run `python3 -B -m unittest discover -s Tools -p 'test_*.py'`.
- [ ] Regenerate the Xcode project with the local config present; verify its bytes are unchanged.
- [ ] Open the project and see both NightWorld and NightWorldWidgets targets.
- [ ] Run `swift test` from the project root; all tests pass.
- [ ] Compile the application scheme for an iPhone simulator with the embedded widget.
- [ ] Run portrait and landscape. Check local clock, up to eight city clocks, map grid, coastline and night lighting.
- [ ] Toggle civil twilight, 12-hour time, city settings and reopen settings. Check persistence.
- [ ] Open Manage world clocks; search by name/timezone, add eight, try to add a ninth, remove a city, drag reorder using Edit. Confirm foreground list/grid and map follow selection/order and persist.
- [ ] Test 5–8 clocks in both landscape clock positions, portrait and small screen sizes. Test with all metadata enabled, 12-hour time and seconds. Check scroll fallback and settings access.
- [ ] Toggle seconds on/off; confirm only foreground clocks display seconds and time accuracy is correct.
- [ ] Toggle day/night phase indicators, offset labels and sunrise/sunset independently. Compare each to known solar conditions and real time zones (Mumbai half-hour; Melbourne summer/winter).
- [ ] Check sunrise/sunset local date for cities across the date line. Compare estimates with a trusted source; ensure event labels refresh with each city's local midnight.
- [ ] In landscape and portrait, check 0–8 selected cities, day offsets, long names and 12-hour times; no clipped text/controls.
- [ ] Set clock intensity to 100% and map intensity to 10%, then reverse them. Verify only the intended area changes; check both day and night profiles.
- [ ] Check markers, coastline outlines, legend and civil twilight independently.
- [ ] Select Manual Night, Daylight and Automatic. Set schedule hours around the current time and check the immediate result and transition at a boundary. Check a day interval spanning midnight and identical hours (night only).
- [ ] Watch for the subtle shift at the next five-minute boundary, including clock/map/gear. Disable the shift and check that the layout returns to its normal position.
- [ ] Confirm the settings gear remains reachable at minimum clock intensity and after rotation. Test all three landscape layouts; portrait remains unchanged.
- [ ] Compare equinox and solstice behavior against a trusted solar reference.

## iPhone
- [ ] Configure automatic signing for both targets with the same team and matching bundle ID prefix; inspect resolved IDs.
- [ ] For an in-place v0.1 update, use the same app ID and team and do not delete the app. Verify prior cities, clock format, twilight and keep-awake settings remain; old intensity migrates to both night sliders and subsequent changes persist.
- [ ] Install and launch on device. Rotate to landscape; check all labels fit and no hardware notch hides the map.
- [ ] Test in Airplane Mode: map and timezones still work.
- [ ] Enable keep awake and leave active; then turn it off and verify normal lock behavior. Background the app to verify idle timer is restored.
- [ ] Set up StandBy and verify the existing combined NightWorld Map is still available.
- [ ] Add NightWorld Daylight to one stack and NightWorld Clocks to the other; inspect readability and tint in a dark room.
- [ ] Edit Clocks and select three cities, 12-hour mode, None, and duplicate cities. Verify deduplication and per-widget settings persist after locking/rebooting.
- [ ] Turn Show local clock off, select the fourth city, then turn local back on. Test four-city layouts with optional phase and difference labels in both widget sizes. Try all None with local hidden.
- [ ] In each of Map, Daylight and Clocks, set automatic hours near current local time, a schedule crossing midnight and matching hours. Verify new parameters are independent per widget; watch OS refresh lag. Fixed colour modes ignore schedule.
- [ ] Try all widgets on the Home Screen in both small and medium sizes. Check clipping, time and legend readability.
- [ ] Verify changes to foreground app settings do not silently modify independently configured widgets.
- [ ] For existing v0.3 Map/Daylight widgets, check Edit Widget appears; remove and re-add if necessary. Confirm Clocks retains prior city/time-format choices or reselect if reset.
- [ ] Configure each colour in full-colour rendering. Compare White/100% with the old red appearance in daylight.
- [ ] Try all five intensity settings. Confirm clock/map sliders in the combined widget only affect their intended area, and that changing one widget does not modify another.
- [ ] Toggle system Home Screen tint and StandBy Night Mode; verify the neutral system-tinted style does not erase map shading or make city text unreadable.
- [ ] Enable map markers, select four cities, None and duplicates. Test visible halo against illuminated land and nighttime land. Hide/show legend.
- [ ] Check every requested city (Melbourne, Athens, Rome, Paris, Miami, Denver, Singapore, Chicago and San Diego) appears in the app and in each editable widget city/marker picker. Verify saved selections are retained.
- [ ] Check very long names and 12-hour time on small and medium widgets. No text or legend should be clipped.
- [ ] Observe Automatic around 07:00 and 19:00 local time, noting possible WidgetKit delays; do not assume system Night Mode and the local schedule coincide.
- [ ] Observe time and solar changes over at least 15 minutes. Note if timeline entries lag or freeze, especially after locking/unlocking.
- [ ] Compare actual local and remote times, including London and LA DST.
- [ ] Check legibility at different display brightness settings and after switching back to the foreground app.
- [ ] Check provisioning expiration/reinstall process if using a free Personal Team.

If Xcode fails: copy the first complete build error and note your Xcode version, SDK and destination. If it is a signing failure, identify each target's bundle identifier and signing team, but don't share account credentials or private signing material.
