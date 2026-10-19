# Sourced by the other scripts. Expects $1 = TV IP (default 192.168.1.7).
ROOT=${0:A:h:h}
TV_IP=${TV_IP:-${1:-192.168.1.7}}
D=$TV_IP:5555
SCREENSAVER_DEBLOATED=com.android.dreams.basic/.Colors
SCREENSAVER_STOCK=com.google.android.apps.tv.dreamx/.service.Backdrop
TV_UNDO_LIST=/data/local/tmp/debloat-disabled.txt

tv() { adb -s $D shell "$@" | tr -d '\r'; }
pkgs() { grep -v '^[[:space:]]*#' $ROOT/packages.txt | awk 'NF{print $1}'; }

connect() {
  adb connect $D >/dev/null 2>&1
  case "$(adb -s $D get-state 2>&1)" in
    device) ;;
    *unauthorized*) echo "TV shows 'Allow USB debugging?' - accept it (tick Always allow) and rerun." >&2; exit 1 ;;
    *) echo "Can't reach $D. TV on? Same network? Developer options > USB debugging on?" >&2; exit 1 ;;
  esac
}
