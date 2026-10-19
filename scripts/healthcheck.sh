#!/bin/zsh
# Read-only stability check. Run before and after any change and diff the output.
# Usage: scripts/healthcheck.sh [TV_IP] [--ui]   (--ui also opens Home, Settings, input picker)
source ${0:A:h}/common.sh
connect

if [[ $2 == --ui ]]; then
  focus() { tv dumpsys window | grep -m1 mCurrentFocus | grep -oE '[A-Za-z0-9_.]+/[A-Za-z0-9_.]+'; }
  tv input keyevent KEYCODE_HOME; sleep 3;                         echo "HOME     -> $(focus)"
  tv am start -n com.android.tv.settings/.MainSettings >/dev/null; sleep 3; echo "Settings -> $(focus)"
  tv input keyevent KEYCODE_TV_INPUT; sleep 3;                     echo "Input    -> $(focus)"
  tv input keyevent KEYCODE_BACK; sleep 1; tv input keyevent KEYCODE_HOME; sleep 2
fi

# gms.persistent, tvcenter and smartservice start on demand; "not running" alone is not a failure.
for p in com.android.systemui com.google.android.apps.tv.launcherx com.vt.tv.input com.google.android.tv.remote.service com.dolby.android.audio.service; do
  [[ -n "$(tv pidof $p)" ]] || echo "WARN: $p not running"
done
echo "uptime:   $(tv cat /proc/uptime | cut -d' ' -f1)s  boot_count: $(tv settings get global boot_count)"
echo "crashes:  $(tv logcat -d -b crash | grep -c 'FATAL EXCEPTION') in crash buffer"
tv logcat -d -b crash | grep -A1 'FATAL EXCEPTION' | grep 'Process:' | sed 's/^.*Process:/          /'
echo "ANRs:     $(tv dumpsys activity processes | grep -c 'ANR')"
echo "network:  $(tv ping -c1 -W2 8.8.8.8 | grep -q '1 received' && echo ok || echo FAIL)"
echo "disabled: $(tv pm list packages -d | wc -l | tr -d ' ') packages"
echo "screensaver: $(tv settings get secure screensaver_components)"
