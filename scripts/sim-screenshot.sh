#!/usr/bin/env bash
# usage: sim-screenshot.sh <app_path> <bundle_id> <out.png> <device_name_prefix> [launch args...]
set -euo pipefail
APP="$1"; BID="$2"; OUT="$3"; KIND="$4"; shift 4

UDID=$(bash "$(dirname "$0")/sim-udid.sh" "$KIND")

echo "Using $KIND simulator $UDID for $OUT"
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl status_bar "$UDID" override --time 9:41 2>/dev/null || true
xcrun simctl install "$UDID" "$APP"
xcrun simctl launch --terminate-running-process "$UDID" "$BID" "$@" >/dev/null
sleep 6
xcrun simctl io "$UDID" screenshot "$OUT" >/dev/null
