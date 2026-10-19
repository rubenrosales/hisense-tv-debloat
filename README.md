# Hisense Google TV debloat (SmartTV 4K FFM, Android 11)

This project removes tracking, telemetry and ad services from a Hisense Google TV over ADB, **without rooting or deleting anything**. Every change is a `pm disable-user --user 0` (reversible with `pm enable`) or a single `settings put`. Each package was disabled in a controlled experiment and verified with a reboot, a health check, a benchmark and an OTA update check.

| | |
|---|---|
| Device | Hisense `SmartTV 4K FFM`, model `65A68FUA`, codename `wuyishan` |
| OS | Android 11 (SDK 30), Google TV, `user` build, security patch 2026-04-05 |
| Firmware | `V0010.01.00U` (OTA version string `0100UQ0520`) |
| Fingerprint | `Hisense/wuyishan/wuyishan:11/RTT2.211209.001/00.00.00.101:user/release-keys` |
| Date | 2026-10-19 |

## Quick start

```sh
brew install --cask android-platform-tools
# TV: Settings > Device Preferences > About > click "Build" 7x
#     Developer options > USB debugging ON (this model has no separate "network debugging"; port 5555 opens anyway)
adb connect <TV_IP>:5555        # accept "Allow USB debugging?" on the TV, tick "Always allow"

./apply.sh <TV_IP>              # disable everything in packages.txt, swap screensaver
adb -s <TV_IP>:5555 reboot
scripts/healthcheck.sh <TV_IP> --ui
scripts/ota-check.sh <TV_IP>    # must show two "200" responses
```

After every firmware update, run `./recheck.sh <TV_IP>`, and add `--fix` to re-disable anything the update turned back on. To undo everything, run `./rollback.sh <TV_IP>` and reboot.

When you're done, turn USB debugging off. While it's on, any device on the LAN can attempt an ADB connection.

## Files

| Path | Purpose |
|---|---|
| `packages.txt` | **Single source of truth.** Packages to disable, each with its reason and test evidence. All scripts read it. |
| `apply.sh` / `rollback.sh` / `recheck.sh` | Apply, undo, and re-check after updates (`--fix`). |
| `scripts/healthcheck.sh` | Read-only stability check: crashes, ANRs, network, key processes, `--ui` exercise. |
| `scripts/ota-check.sh` | Triggers the Hisense updater and prints the server exchange. |
| `scripts/benchmark.sh` | **Reboots** the TV, then measures boot time, RAM, cold starts and OTA. Writes to `logs/perf_<label>.txt`. |
| `logs/changes.log` | Timestamped log of every change made during the session, including experiments, with undo commands. |
| `logs/perf_A_stock.txt`, `logs/perf_B_debloated.txt` | A/B benchmark results. |
| `logs/inventory/` | Stock package lists: `system.txt` (135), `user.txt` (21), `enabled_stock.txt` (156). |

The TV also keeps its own undo list at `/data/local/tmp/debloat-disabled.txt`.

## What is changed

### Disabled packages (11)
See `packages.txt` for the evidence column.

| Package | Category | Why |
|---|---|---|
| `com.hisense.evservice` | Tracking | Hisense **ACR** (automatic content recognition, which records what's on screen). Components: `ACRProvider`, `ACRReceiver`, `ACRService`, `ConsentActivity`, `PromotionActivity`. Has INTERNET and PACKAGE_USAGE_STATS. |
| `com.hisense.tv.smartsense` | Telemetry | `LogReportManagerService`, `LogReportContentProvider`, Firebase log reporting, `DynamicDomainContentProvider`. Shares system UID 1000, so it has RECORD_AUDIO, ACCESS_FINE_LOCATION, READ_LOGS and DUMP. |
| `com.vt.tv.smartsense.ui` | Telemetry | UI companion of smartsense. |
| `com.google.android.feedback` | Telemetry | Bug-report uploader with READ_LOGS. |
| `com.google.android.apps.nbu.smartconnect.tv` | Unneeded | Data meter and VPN for metered mobile connections. |
| `net.vidaatv.android.tv` | Ads | VIDAA ad-supported free channels. Handles `GLOBAL_BUTTON`, so one remote key now does nothing. |
| `com.google.android.apps.tv.dreamx` | Ads | Ambient-mode screensaver (`.service.Backdrop`) that shows promoted content. |
| `com.hisense.storemode` | Unneeded | Retail demo mode. |
| `com.hisense.alexa` | Unneeded | Alexa integration. The owner confirmed it's unused. |
| `com.google.android.play.games` | Unneeded | Play Games. |
| `com.google.android.youtube.tvmusic` | Unneeded | YouTube Music. The owner confirmed it's unused. |

### Settings changed (1)
| Setting | Stock | Debloated | Why |
|---|---|---|---|
| `secure screensaver_components` | `com.google.android.apps.tv.dreamx/.service.Backdrop` | `com.android.dreams.basic/.Colors` | Without this, the screensaver still points at the disabled `dreamx`. |

### Deliberately NOT changed
These are the decisions most likely to be second-guessed, so here is the reasoning.

| Package | Why it was kept |
|---|---|
| `com.vt.interact` | Runs a persistent `InteractMainService` whose purpose is unconfirmed. It may power the phone remote or second screen. The rule is: unknown means leave it. |
| `com.vt.eula` | Exposes `EulaStateProvider`, which other Hisense apps query. Disabling it may make them think the EULA wasn't accepted. |
| `com.hisense.tv.smartservice` | Core Hisense service. It also hosts a `FirebaseLogReportProvider`, but its other dependents are unknown. |
| `com.hisense.udpserver` | `AIDLUdpScanService`, which is LAN discovery, probably for the phone remote app. |
| `com.vt.roomcalibration` | Audio room calibration, a real feature. It was disabled during experiments and then re-enabled because there was no good reason to keep it off. |
| `com.vt.tv.aiot` | Smart-home connectivity. The owner chose to keep it. It was tested disabled without issues. |
| `com.hisense.hibrowser` | Browser. The owner chose to keep it. It was tested disabled without issues. |
| `com.hisense.tv.ota`, `com.vt.tv.usbota`, `com.hisense.remoteupgrade`, `com.hisense.audio_update_service` | Updates. **Never touch these.** |
| `com.google.android.apps.tv.launcherx` | Google TV home screen. Replacing it would remove most home-screen ads, but needs a sideloaded third-party launcher. It was rejected as a new security risk. |
| AirPlay, Miracast, HomeKit and casting packages; Prime Video; Disney+; Netflix; all user apps | The owner uses them. |
| Everything `com.google.android.gms`, `gsf`, `vending`, `com.android.*`, `mediatek.*`, `vt.tv.input`, `tvcenter`, `dolby` | Core OS, Play services, input and HDMI, tuner, audio. |

Private DNS ad and tracker blocking (for example AdGuard DNS) was considered and **skipped at the owner's request**. If added later, re-run `scripts/ota-check.sh`, because the OTA servers (`*.intsmarthub.com`) must stay reachable.

## Results (A/B, same script, each run after a fresh reboot)

| Metric | Stock (A) | Debloated (B) |
|---|---|---|
| Used PSS | 1,059,743 KB | 1,000,854 KB (**−59 MB**) |
| Free RAM | 585,566 KB | 631,074 KB (**+45 MB**) |
| MemAvailable | 515 MB | 543 MB |
| Boot to `sys.boot_completed` | 28 s | 28 s |
| Settings cold start (median of 3) | 578 ms | 563 ms |
| YouTube cold start (median of 3) | 1085 ms | 1116 ms |
| Home cold start | 810 ms | 766 ms |
| OTA check | 200, 200, "no match upgrade rule" | **identical** |

Cold-start runs vary about 2× from run to run (for example 377–760 ms), so the speed differences are noise. The real gains are privacy, ad surface and about 60 MB of RAM. A load average of about 28 is **normal on this TV even when stock**, so it's not a symptom.

## Key findings for debugging

1. **OTA depends on smartsense, but has a fallback.** `com.hisense.tv.ota` queries `content://com.hisense.smartsense.domain` for server hostnames. With smartsense disabled, it logs `Failed to find provider info for com.hisense.smartsense.domain` and falls back to the hardcoded hosts `base-auth.intsmarthub.com` (sign-in) and `ota-tv.intsmarthub.com/upgrade/check_version`. Both return 200. The A/B results are identical. If a future firmware removes that fallback, OTA will break: re-enable `com.hisense.tv.smartsense` first.
2. **Expected boot-time log noise.** `customerlauncher`, `netflix.ninja` and a few short-lived processes each log `Failed to find provider info for com.hisense.smartsense.domain` once at boot. This was measured at 0 occurrences in the following 60 s, so it isn't a retry loop and is harmless.
3. **Unrelated pre-existing noise:**
   - `Failed to find provider info for com.google.android.apps.youtube.tvunplugged.client.provider`, logged by launcherx because YouTube TV isn't installed.
   - An old `com.mb.android` (Emby) crash from 2026-10-09.
4. **`smartservice` no longer auto-starts at boot.** It ran before the debloat (probably started by smartsense). No functional loss was observed. If a Hisense feature misbehaves, check this first.
5. **`healthcheck.sh` "not running" warnings** for `gms.persistent`, `tvcenter` and `smartservice` aren't failures, because those processes start on demand.
6. **Persistence:** Android writes package-restriction state lazily, so wait at least 15–20 s after `pm disable-user` before rebooting. `apply.sh` does this.

## Debugging playbook

| Symptom | Likely cause | Action |
|---|---|---|
| Firmware update fails | smartsense domain fallback removed | `pm enable com.hisense.tv.smartsense`, then run `scripts/ota-check.sh` |
| A remote button does nothing | `net.vidaatv.android.tv` owned it | `pm enable net.vidaatv.android.tv` |
| A Hisense feature (picture or voice smarts) is broken | smartsense, or smartservice not starting | Re-enable `com.hisense.tv.smartsense` and `com.vt.tv.smartsense.ui` |
| Screensaver blank or missing | Setting points at a disabled dream | `settings put secure screensaver_components com.android.dreams.basic/.Colors` |
| Anything after an update | Update re-enabled packages or changed behavior | `./recheck.sh`, then bisect: enable half the list, test, repeat |
| Boot loop (has never happened) | — | Recovery mode, then factory reset. Disabled-user state is wiped by a reset. |

Bisect method: for each suspect, run `pm enable <pkg>`, wait 20 s, reboot, then run `scripts/healthcheck.sh --ui` and `scripts/ota-check.sh`. Record the result in `logs/changes.log`.

## How this was done (experiment log)

All of these steps are in `logs/changes.log` with timestamps.

1. **Recon (read-only).** Collected the package inventory into `logs/inventory/`. Nothing was disabled at stock.
2. **Classification.** Sorted packages into Keep, Tier A (obvious bloat), Tier B (probable bloat, needs inspection) and Tier C (owner's choice). Unknown packages are never touched.
3. **Inspection.** For each Tier B package, checked permissions, components and intent actions with `dumpsys package <pkg>`. This found ACR in `evservice` and telemetry in `smartsense`, and moved `vt.eula` and `vt.interact` to Keep.
4. **Experiments, one at a time or in small batches, with `healthcheck.sh` after each:**
   - Exp 1: `play.games` (canary)
   - Exp 2: `storemode`, `hibrowser`, `alexa`, `youtube.tvmusic`
   - Exp 3: `evservice` (ACR), with a logcat scan for dependents
   - Exp 4: `aiot`, `roomcalibration`, `smartconnect`, `feedback`, `vidaatv`
   - Exp 5: `smartsense`, plus UI exercise (Home, Settings, input picker)
   - Exp 6: `smartsense.ui`, `dreamx`, plus the screensaver repoint
   - Reboot test: all changes persisted, zero crashes. A missing-provider log line led to the OTA investigation in finding 1.
5. **A/B benchmark.** Re-enabled everything, rebooted, measured (A). Then applied the final approved list, rebooted, measured (B).
6. **Final list approved by the owner.** `roomcalibration` was dropped (no good reason to disable it). `hibrowser` and `aiot` were kept by owner choice.

Prior art consulted: [Ansub/tv-detox](https://github.com/Ansub/tv-detox), which contributed the on-device undo list, the persistence delay, and the re-check-after-update idea, plus XDA Hisense threads. No public source documented these Hisense package names, so every decision here comes from on-device inspection.

## Menu settings (can't be done over ADB; do them by hand)
- Settings > Privacy > Ads > **Opt out of ads personalization**
- Settings > Privacy > **Usage & Diagnostics: off**
- Developer options > **USB debugging: off** when you're done
