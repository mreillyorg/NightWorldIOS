# NightWorld v0.2 acceptance checklist

The boxes below are for local testing, not completed test results.

## Mac
- [ ] Open the project and see both NightWorld and NightWorldWidgets targets.
- [ ] Run `swift test` from the project root; all tests pass.
- [ ] Compile the application scheme for an iPhone simulator with the embedded widget.
- [ ] Run portrait and landscape. Check local clock, four city rows, map grid, coastline and night lighting.
- [ ] Toggle civil twilight, 12-hour time, city settings and reopen settings. Check persistence.
- [ ] In landscape and portrait, check 0–4 selected cities, day offsets, long names and 12-hour times; no clipped text/controls.
- [ ] Set clock intensity to 100% and map intensity to 10%, then reverse them. Verify only the intended area changes; check both day and night profiles.
- [ ] Check markers, coastline outlines, legend and civil twilight independently.
- [ ] Select Manual Night, Daylight and Automatic. Set schedule hours around the current time and check the immediate result and transition at a boundary. Check a day interval spanning midnight and identical hours (night only).
- [ ] Watch for the subtle shift at the next five-minute boundary, including clock/map/gear. Disable the shift and check that the layout returns to its normal position.
- [ ] Confirm the settings gear remains reachable at minimum clock intensity and after rotation.
- [ ] Compare equinox and solstice behavior against a trusted solar reference.

## iPhone
- [ ] Configure automatic signing for both targets with the same team and matching bundle ID prefix; inspect resolved IDs.
- [ ] For an in-place v0.1 update, use the same app ID and team and do not delete the app. Verify prior cities, clock format, twilight and keep-awake settings remain; old intensity migrates to both night sliders and subsequent changes persist.
- [ ] Install and launch on device. Rotate to landscape; check all labels fit and no hardware notch hides the map.
- [ ] Test in Airplane Mode: map and timezones still work.
- [ ] Enable keep awake and leave active; then turn it off and verify normal lock behavior. Background the app to verify idle timer is restored.
- [ ] Set up StandBy, add NightWorld Map, inspect readability and red tint in a dark room.
- [ ] Observe time and solar changes over at least 15 minutes. Note if timeline entries lag or freeze, especially after locking/unlocking.
- [ ] Compare actual local and remote times, including London and LA DST.
- [ ] Check legibility at different display brightness settings and after switching back to the foreground app.
- [ ] Check provisioning expiration/reinstall process if using a free Personal Team.

If Xcode fails: copy the first complete build error and note your Xcode version, SDK and destination. If it is a signing failure, identify each target's bundle identifier and signing team, but don't share account credentials or private signing material.
