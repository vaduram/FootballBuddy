#!/usr/bin/env bash
# usage: sim-udid.sh <device_name_prefix>   prints the UDID of the first available simulator with that prefix
set -euo pipefail
xcrun simctl list devices available -j | python3 -c "
import json, sys
devices = json.load(sys.stdin)['devices']
print(next(d['udid'] for runtime in devices.values() for d in runtime if d['name'].startswith(sys.argv[1])))
" "$1"
