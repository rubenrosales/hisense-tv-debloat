#!/bin/zsh
# Verify Hisense firmware updates still work: opens the updater and prints the server exchange.
# Healthy output: "response: 0, 200", ".../upgrade/check_version", "response: 1, 200", then a state change.
# Usage: scripts/ota-check.sh [TV_IP]
source ${0:A:h}/common.sh
connect
adb -s $D logcat -c
tv am start -n com.hisense.tv.ota/.SysUpgradeActivity >/dev/null; sleep 25
adb -s $D logcat -d | tr -d '\r' | grep -E "execute:|response: |HiCloudVersionChecker|new upgrade version|set state from CHECKING|smartsense.domain|domainName" | sed 's/^.*: //'
tv input keyevent KEYCODE_HOME
