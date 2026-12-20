#!/usr/bin/env bash
# usage: sim-screenshot.sh <app_path> <bundle_id> <device_name_prefix> <out_prefix> <screen>...
# Boots and installs once, then opens each demo screen (-demo -screen <screen>) and saves <out_prefix>-<screen>.png.
# SIM_LAUNCH_ARGS adds launch arguments, e.g. "-AppleLanguages (cs) -AppleLocale cs_CZ".
# SIM_DISPLAYS lists display ids to capture separately (iPhone Duo: "1 3"); files get a -d<id> suffix.
set -euo pipefail
APP="$1"; BID="$2"; KIND="$3"; PREFIX="$4"; shift 4

stamp() { echo "[$(date +%H:%M:%S)] $*"; }

# A screen that never launched or died after launch is recorded here; the script fails at the end, after every shot is taken.
rm -f "$PREFIX-crashed.txt"

UDID=$(bash "$(dirname "$0")/sim-udid.sh" "$KIND")
stamp "Using $KIND simulator $UDID"
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b >/dev/null
stamp "Booted"
xcrun simctl status_bar "$UDID" override --time 9:41 2>/dev/null || true
# The iPhone app follows the system appearance; the simulator starts light.
xcrun simctl ui "$UDID" appearance "${APPEARANCE:-dark}" 2>/dev/null || true
xcrun simctl install "$UDID" "$APP"
stamp "Installed"
if [ -n "${SIM_DISPLAYS:-}" ]; then
    xcrun simctl io "$UDID" enumerate 2>&1 | head -40 || true
fi

for screen in "$@"; do
    # The watch simulator sometimes refuses a launch ("Scene update failed"); a later try usually works.
    launched=""
    for attempt in 1 2 3; do
        # shellcheck disable=SC2086 # SIM_LAUNCH_ARGS is a list of words
        if launched=$(xcrun simctl launch --terminate-running-process "$UDID" "$BID" -demo -screen "$screen" ${SIM_LAUNCH_ARGS:-}); then
            break
        fi
        launched=""
        stamp "$screen: launch failed (try $attempt of 3)"
        sleep 5
    done
    if [ -z "$launched" ]; then
        echo "::error::$screen: the app could not be launched after 3 tries, so there is no screenshot"
        echo "$screen" >> "$PREFIX-crashed.txt"
        continue
    fi
    pid=${launched##*: }
    sleep 4
    # A demo screen that crashes leaves the home screen in the shot; flag it instead of passing silently.
    if [ -n "$pid" ] && ! xcrun simctl spawn "$UDID" launchctl list 2>/dev/null | awk '{print $1}' | grep -qx "$pid"; then
        echo "::error::$screen: the app was not running 4 s after launch (crashed), so its screenshot may show the home screen"
        echo "$screen" >> "$PREFIX-crashed.txt"
    fi
    if [ -n "${SIM_DISPLAYS:-}" ]; then
        for display in $SIM_DISPLAYS; do
            xcrun simctl io "$UDID" screenshot --display="$display" "$PREFIX-$screen-d$display.png" >/dev/null 2>&1 || stamp "no display $display"
        done
    else
        shot="$PREFIX-$screen.png"
        xcrun simctl io "$UDID" screenshot "$shot" >/dev/null 2>&1
        # An all-black iPhone frame compresses to about 70 KB, a real screen to 170 KB or more. The demo analyses its
        # whole history before the first frame, which takes a slow runner 10 s or more, so a blank frame is retaken
        # for up to 18 s. Watch screens are legitimately small, so only iPhones retry.
        if [[ "$KIND" == iPhone* ]]; then
            for _ in 1 2 3 4 5 6; do
                [ "$(wc -c < "$shot")" -ge 100000 ] && break
                sleep 3
                xcrun simctl io "$UDID" screenshot "$shot" >/dev/null 2>&1
                stamp "$screen: retook a blank screenshot"
            done
            if [ "$(wc -c < "$shot")" -lt 100000 ]; then
                echo "::warning::$screen: the screenshot is still blank 22 s after launch"
            fi
        fi
    fi
    stamp "$screen"
done

if [ -s "$PREFIX-crashed.txt" ]; then
    echo "::error::$(wc -l < "$PREFIX-crashed.txt" | tr -d ' ') screen(s) crashed or could not be launched after 3 tries: $(tr '\n' ' ' < "$PREFIX-crashed.txt")"
    exit 1
fi
