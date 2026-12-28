#!/usr/bin/env bash
# usage: bash scripts/set-bundle-id.sh app.example.name
# Renames the app's identifier everywhere it is written: the four bundles, App Group, background task, backup type,
# iCloud container, subscriptions, logs, CI. Only before the first upload: App Store Connect never lets it change afterwards.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
new=${1:-}
if ! [[ "$new" =~ ^[A-Za-z][A-Za-z0-9-]*(\.[A-Za-z0-9-]+){2,}$ ]]; then
	echo "usage: bash scripts/set-bundle-id.sh app.example.name (at least three parts: letters, digits, hyphens)" >&2
	exit 1
fi
old=$(awk '$1 == "IOS_BUNDLE_ID:" { print $2; exit }' .github/workflows/ci-apple.yml | tr -d '\r')
export OLD="$old" NEW="$new" OLD_PREFIX="${old%.*}" NEW_PREFIX="${new%.*}"
git grep -lF "$old" -- . ':!docs/research' ':!docs/ROZHODNUTI.md' | while IFS= read -r file; do
	perl -pi -e 's/\Q$ENV{OLD}\E/$ENV{NEW}/g' "$file"
	echo "$file"
done
perl -pi -e 's/^(  bundleIdPrefix: )\Q$ENV{OLD_PREFIX}\E(?=\s*$)/$1$ENV{NEW_PREFIX}/' project.yml
echo "$old -> $new"
