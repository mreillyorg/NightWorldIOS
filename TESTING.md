# NightWorld v0.1 acceptance checklist

The boxes below are for local testing, not completed test results.

## Mac
- [ ] Open the project and see both NightWorld and NightWorldWidgets targets.
- [ ] Run `swift test` from the project root; all tests pass.
- [ ] Compile the application scheme for an iPhone simulator with the embedded widget.
- [ ] Run portrait and landscape. Check local clock, four city rows, map grid, coastline and night lighting.
- [ ] Toggle civil twilight, 12-hour time, intensity, city settings and reopen settings. Check persistence.
- [ ] Compare equinox and solstice behavior against a trusted solar reference.

## iPhone
- [ ] Configure automatic signing for both targets with the same team and matching bundle ID prefix.
- [ ] Install and launch on device. Rotate to landscape; check all labels fit and no hardware notch hides the map.
- [ ] Test in Airplane Mode: map and timezones still work.
- [ ] Enable keep awake and leave active; then turn it off and verify normal lock behavior. Background the app to verify idle timer is restored.
- [ ] Set up StandBy, add NightWorld Map, inspect readability and red tint in a dark room.
- [ ] Observe time and solar changes over at least 15 minutes. Note if timeline entries lag or freeze, especially after locking/unlocking.
- [ ] Compare actual local and remote times, including London and LA DST.
- [ ] Check legibility at different display brightness settings and after switching back to the foreground app.
- [ ] Check provisioning expiration/reinstall process if using a free Personal Team.

If Xcode fails: copy the first complete build error and note your Xcode version, SDK and destination. If it is a signing failure, identify each target's bundle identifier and signing team, but don't share account credentials or private signing material.
