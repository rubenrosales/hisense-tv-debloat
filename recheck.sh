#!/bin/zsh
# Run after a firmware update: reports anything the update re-enabled. Add --fix to re-disable it.
# Usage: ./recheck.sh [TV_IP] [--fix]
source ${0:A:h}/scripts/common.sh
FIX=$2
connect

off=$(tv pm list packages -d)
for p in $(pkgs); do
  tv pm list packages $p | grep -qx "package:$p" || { echo "  gone  $p"; continue; }
  if print -r -- "$off" | grep -qx "package:$p"; then echo "  ok    $p"
  elif [[ $FIX == --fix ]]; then tv pm disable-user --user 0 $p >/dev/null; echo "  fixed $p"
  else echo "  ON    $p  (re-enabled by update; run with --fix)"; fi
done
ss=$(tv settings get secure screensaver_components)
if [[ $ss == $SCREENSAVER_DEBLOATED ]]; then echo "  ok    screensaver"
elif [[ $FIX == --fix ]]; then tv settings put secure screensaver_components $SCREENSAVER_DEBLOATED; echo "  fixed screensaver"
else echo "  ON    screensaver=$ss"; fi
