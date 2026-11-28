#!/usr/bin/env bash
# usage: sim-screenshot.sh <app_path> <bundle_id> <device_name_prefix> <out_prefix> <screen>...
# Boots and installs once, then opens each demo screen (-demo -screen <screen>) and saves <out_prefix>-<screen>.png.
# SIM_LAUNCH_ARGS adds launch arguments, e.g. "-AppleLanguages (cs) -AppleLocale cs_CZ".
set -euo pipefail
APP="$1"; BID="$2"; KIND="$3"; PREFIX="$4"; shift 4

stamp() { echo "[$(date +%H:%M:%S)] $*"; }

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

for screen in "$@"; do
    # shellcheck disable=SC2086 # SIM_LAUNCH_ARGS is a list of words
    xcrun simctl launch --terminate-running-process "$UDID" "$BID" -demo -screen "$screen" ${SIM_LAUNCH_ARGS:-} >/dev/null
    sleep 4
    xcrun simctl io "$UDID" screenshot "$PREFIX-$screen.png" >/dev/null 2>&1
    stamp "$screen"
done
