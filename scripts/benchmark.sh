#!/bin/zsh
# REBOOTS the TV, times boot, lets it settle 120s, measures RAM / cold starts, runs an OTA check.
# Usage: scripts/benchmark.sh [TV_IP] <label>     -> logs/perf_<label>.txt
source ${0:A:h}/common.sh
LABEL=${2:?usage: benchmark.sh [TV_IP] <label>}
OUT=$ROOT/logs/perf_$LABEL.txt
connect
median() { print -l "$@" | sort -n | sed -n "$(( ($# + 1) / 2 ))p"; }

coldstart() { # pkg/activity -> median TotalTime of 3 cold starts
  local pkg=${1%%/*} t=()
  for i in 1 2 3; do
    tv am force-stop $pkg; sleep 2
    t+=$(tv am start -W -n $1 | grep TotalTime | awk '{print $2}')
    sleep 3; tv input keyevent KEYCODE_HOME; sleep 3
  done
  echo "$(median $t) ms (runs: $t)"
}

{
  echo "=== $LABEL  $(date '+%F %T')"
  adb -s $D reboot; t0=$(date +%s); sleep 5
  until [[ "$(adb -s $D shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == "1" ]]; do
    sleep 1; adb connect $D >/dev/null 2>&1
  done
  echo "boot_to_completed: $(( $(date +%s) - t0 ))s"
  sleep 120
  echo "loadavg: $(tv cat /proc/loadavg)"
  echo "MemAvailable: $(tv grep MemAvailable /proc/meminfo | awk '{print int($2/1024)}') MB"
  echo "processes: $(tv ps -A | wc -l)"
  tv dumpsys meminfo | grep -E "^ *(Total RAM|Free RAM|Used RAM)" | sed 's/^ */  /'
  echo "settings cold start: $(coldstart com.android.tv.settings/.MainSettings)"
  echo "youtube cold start:  $(coldstart com.google.android.youtube.tv/com.google.android.apps.youtube.tv.activity.ShellActivity)"
  tv am force-stop com.google.android.apps.tv.launcherx; sleep 2
  echo "home cold start:     $(tv am start -W -a android.intent.action.MAIN -c android.intent.category.HOME | grep TotalTime | awk '{print $2}') ms"
  echo "--- OTA check"
  adb -s $D logcat -c
  tv am start -n com.hisense.tv.ota/.SysUpgradeActivity >/dev/null; sleep 25
  adb -s $D logcat -d | tr -d '\r' | grep -E "check_version|response: |HiCloudVersionChecker|new upgrade version|set state from CHECKING" | sed 's/^.*: //'
  tv input keyevent KEYCODE_HOME
} | tee $OUT
