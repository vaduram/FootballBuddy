#!/usr/bin/env bash
# usage: bump-build.sh [number]   raises CURRENT_PROJECT_VERSION in project.yml by one (or to <number>) and prints it
# Run before every archive for TestFlight, then `xcodegen generate`; commit the change after the upload (docs/TESTFLIGHT.md).
set -euo pipefail
file="$(dirname "${BASH_SOURCE[0]}")/../project.yml"
current=$(awk -F'"' '/^    CURRENT_PROJECT_VERSION:/ {print $2; exit}' "$file")
if ! [[ "$current" =~ ^[0-9]+$ ]]; then
	echo "CURRENT_PROJECT_VERSION in $file is missing or not a whole number" >&2
	exit 1
fi
next=${1:-$((current + 1))}
if ! [[ "$next" =~ ^[0-9]+$ ]] || [ "$next" -le "$current" ]; then
	echo "the new build number must be a whole number above $current" >&2
	exit 1
fi
awk -v n="$next" '!done && /^    CURRENT_PROJECT_VERSION:/ { print "    CURRENT_PROJECT_VERSION: \"" n "\""; done = 1; next } { print }' "$file" > "$file.tmp"
mv "$file.tmp" "$file"
echo "$next"
