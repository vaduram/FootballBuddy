#!/usr/bin/env bash
# usage: sim-screenshot.sh <app_path> <bundle_id> <out.png> <device_name_prefix> [launch args...]
set -euo pipefail
APP="$1"; BID="$2"; OUT="$3"; KIND="$4"; shift 4

UDID=$(xcrun simctl list devices available -j | python3 -c "
import json, sys
devices = json.load(sys.stdin)['devices']
print(next(d['udid'] for runtime in devices.values() for d in runtime if d['name'].startswith(sys.argv[1])))
" "$KIND")

echo "Using $KIND simulator $UDID"
xcrun simctl boot "$UDID" || true
xcrun simctl bootstatus "$UDID" -b
xcrun simctl status_bar "$UDID" override --time 9:41 2>/dev/null || true
xcrun simctl install "$UDID" "$APP"
xcrun simctl launch --terminate-running-process "$UDID" "$BID" "$@"
sleep 6
xcrun simctl io "$UDID" screenshot "$OUT"
