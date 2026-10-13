#!/bin/sh
# Single-touch emulator input; requires existing Android platform tools.
set -eu
fail() { printf '%s\n' "$*" >&2; exit 2; }
cmd=${1:-}; [ $# -gt 0 ] && shift
case "$cmd" in boot|stop|ready|foreground|open|size|tap|hold|shot|rec|frames) ;; *) fail 'usage: device.sh boot|stop|ready|foreground|open LINK|size|tap X Y|hold X1 Y1 X2 Y2 MS|shot FILE|rec FILE SECONDS|frames' ;; esac
sdk=${ANDROID_HOME:?set ANDROID_HOME to an existing SDK}
serial=${ANDROID_SERIAL:?select an emulator serial explicitly}
case "$serial" in emulator-*) ;; *) fail 'only an emulator serial is accepted' ;; esac
port=${serial#emulator-}
case "$port" in ''|*[!0-9]*) fail 'invalid emulator serial' ;; esac
adb() { "$sdk/platform-tools/adb" -s "$serial" "$@"; }
integer() { case "$1" in ''|*[!0-9]*) fail 'coordinates/durations must be nonnegative integers' ;; esac; }
package=${QA_PACKAGE:-com.roblox.client}
case "$package" in ''|*[!a-zA-Z0-9._]*) fail 'invalid package name' ;; esac
case "$cmd" in
boot)
    avd=${QA_AVD:?set QA_AVD to an existing emulator image}
    if [ "${QA_HEADLESS:-0}" = 1 ]; then
        nohup "$sdk/emulator/emulator" -avd "$avd" -port "$port" -no-window -no-audio >/dev/null 2>&1 &
    else
        nohup "$sdk/emulator/emulator" -avd "$avd" -port "$port" -no-audio >/dev/null 2>&1 &
    fi
    count=0
    until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; do
        count=$((count + 1)); [ "$count" -le 60 ] || fail 'emulator boot timed out'
        sleep 2
    done
    printf 'emulator boot completed\n' ;;
stop) adb emu kill ;;
ready) adb shell pm path "$package" | grep -q '^package:' || fail 'selected app is not installed' ;;
foreground) adb shell dumpsys activity activities ;;
open)
    [ $# -eq 1 ] || fail 'open requires an authorized test-place link'
    case "$1" in roblox://placeId=*) ;; *) fail 'expected a Roblox test-place link' ;; esac
    identifier=${1#roblox://placeId=}; integer "$identifier"
    adb shell am start -a android.intent.action.VIEW -d "$1" ;;
size) adb shell wm size ;;
tap)
    [ $# -eq 2 ] || fail 'tap requires X Y'
    integer "$1"; integer "$2"; adb shell input tap "$1" "$2" ;;
hold)
    [ $# -eq 5 ] || fail 'hold requires X1 Y1 X2 Y2 MS'
    for value in "$@"; do integer "$value"; done
    adb shell input swipe "$1" "$2" "$3" "$4" "$5" ;;
shot) [ $# -eq 1 ] || fail 'shot requires a local filename'; adb exec-out screencap -p > "$1" ;;
rec)
    [ $# -eq 2 ] || fail 'rec requires a local filename and seconds'
    integer "$2"; [ "$2" -gt 0 ] || fail 'recording duration must be positive'
    remote="/sdcard/example-qa-$$.mp4"
    trap 'adb shell rm -f "$remote" >/dev/null 2>&1 || true' 0
    adb shell screenrecord --time-limit "$2" "$remote"
    adb pull "$remote" "$1" ;;
frames) adb shell dumpsys gfxinfo "$package" ;;
esac
