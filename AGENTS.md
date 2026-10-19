# Instructions for agents working on this repo

Read `README.md` first. It has the device fingerprint, what changed and why, the key findings, and the debugging playbook.

## Hard rules
- **Disable only.** Use `pm disable-user --user 0` and never `pm uninstall`, root, remount, or flash.
- **Never touch** OTA and update packages (`com.hisense.tv.ota`, `com.vt.tv.usbota`, `com.hisense.remoteupgrade`, `com.hisense.audio_update_service`), `com.google.android.gms`, `gsf`, `vending`, `com.android.*`, `mediatek.*`, `vt.tv.input`, `tvcenter`, `dolby`, or the launcher.
- **Unknown means leave it.** Inspect with `dumpsys package <pkg>` (permissions, components, intent actions) before proposing a change.
- **One change, one test:** apply the change, run `scripts/healthcheck.sh --ui`, run `scripts/ota-check.sh` when touching anything Hisense, then reboot-test before declaring success.
- **Log every change** to `logs/changes.log` with an undo command. Update `packages.txt` (with reason and evidence) and `README.md` tables in the same commit.
- **Ask the owner** before changing anything they use (streaming apps, casting, AirPlay) and before any reboot during normal use.
- Wait at least 20 s after disabling before rebooting, so Android persists the state.

## Gotchas
- Inside zsh scripts, don't put `adb -s X shell` in a string variable, because it won't word-split. Use the `tv()` function in `scripts/common.sh`.
- `tv()` joins arguments into one remote command string, so quoting such as `cut -d' '` gets lost. Pipe to host tools instead.
- `scripts/benchmark.sh` **reboots the TV**.
- If `packages.txt` doesn't match the device model or SDK, `apply.sh` warns. Package sets differ across Hisense models.
