#!/bin/zsh
# Apply the debloat: disable everything in packages.txt and swap the screensaver.
# Usage: ./apply.sh [TV_IP]
source ${0:A:h}/scripts/common.sh
connect

model=$(tv getprop ro.product.model); sdk=$(tv getprop ro.build.version.sdk)
echo "TV: $model (SDK $sdk)"
[[ $model == "SmartTV 4K FFM" && $sdk == 30 ]] || echo "WARNING: tested only on 'SmartTV 4K FFM' SDK 30. Check each package before trusting this list."

for p in $(pkgs); do
  tv pm list packages $p | grep -qx "package:$p" || { echo "  skip  $p (not installed)"; continue; }
  tv "grep -qx $p $TV_UNDO_LIST 2>/dev/null || echo $p >> $TV_UNDO_LIST"
  echo "  $(tv pm disable-user --user 0 $p)"
done
tv settings put secure screensaver_components $SCREENSAVER_DEBLOATED

# Android writes package state to disk lazily; rebooting too soon can lose the change.
echo "Waiting 20s for Android to persist package state..."; sleep 20
echo "Done. Reboot the TV, then run scripts/healthcheck.sh."
