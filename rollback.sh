#!/bin/zsh
# Undo the debloat: re-enable every package in packages.txt and restore the stock screensaver.
# Usage: ./rollback.sh [TV_IP]
source ${0:A:h}/scripts/common.sh
connect

for p in $(pkgs); do echo "  $(tv pm enable $p)"; done
tv settings put secure screensaver_components $SCREENSAVER_STOCK
tv rm -f $TV_UNDO_LIST
echo "Restored. Wait 20s, then reboot the TV."
