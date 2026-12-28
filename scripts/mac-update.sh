#!/usr/bin/env bash
# usage: bash scripts/mac-update.sh        TEAM=<team ID> in front of it switches to another team
# Pulls the current branch and regenerates FootballBuddy.xcodeproj without losing the signing picked in Xcode:
# the team and a renamed complication bundle id are read from the old project and kept in ~/.footballbuddy-signing.
# XcodeGen comes from PATH, else ~/xcodegen-dist; if neither exists, the version CI uses is downloaded there.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

saved="$HOME/.footballbuddy-signing"
pbxproj=FootballBuddy.xcodeproj/project.pbxproj
default_complication=app.footballbuddy.player.watchkitapp.complication

team=""
complication=""
if [ -f "$saved" ]; then
	team=$(awk -F= '$1 == "team" { print $2 }' "$saved")
	complication=$(awk -F= '$1 == "complication" { print $2 }' "$saved")
fi
if [ -f "$pbxproj" ]; then
	found=$(grep -oE 'DEVELOPMENT_TEAM = "?[A-Z0-9]{10}"?;' "$pbxproj" | head -n 1 | sed -E 's/.* = "?([A-Z0-9]+)"?;/\1/' || true)
	if [ -n "$found" ]; then team=$found; fi
	found=$(grep -oE 'PRODUCT_BUNDLE_IDENTIFIER = "?[A-Za-z0-9.-]*complication[A-Za-z0-9.-]*"?;' "$pbxproj" \
		| sed -E 's/.* = "?([^";]+)"?;/\1/' | grep -vxF "$default_complication" | head -n 1 || true)
	if [ -n "$found" ]; then complication=$found; fi
fi
team=${TEAM:-$team}
# A name picked for an earlier identifier of the app: iOS refuses a widget whose id does not start with the app's.
case "$complication" in
	"${default_complication%.complication}".*) ;;
	*) complication="" ;;
esac
printf 'team=%s\ncomplication=%s\n' "$team" "$complication" > "$saved"

git pull --ff-only

xcodegen=$(command -v xcodegen || true)
if [ -z "$xcodegen" ]; then
	xcodegen="$HOME/xcodegen-dist/xcodegen/bin/xcodegen"
	if [ ! -x "$xcodegen" ]; then
		workflow=.github/workflows/ci-apple.yml
		version=$(awk -F'"' '/^  XCODEGEN_VERSION:/ { print $2; exit }' "$workflow")
		sha256=$(awk -F'"' '/^  XCODEGEN_SHA256:/ { print $2; exit }' "$workflow")
		echo "Downloading XcodeGen $version (the version CI uses) to ~/xcodegen-dist"
		tmp=$(mktemp -d)
		curl -fsSL -o "$tmp/xcodegen.zip" "https://github.com/yonaskolb/XcodeGen/releases/download/$version/xcodegen.zip"
		echo "$sha256  $tmp/xcodegen.zip" | shasum -a 256 -c -
		rm -rf "$HOME/xcodegen-dist"
		unzip -q "$tmp/xcodegen.zip" -d "$HOME/xcodegen-dist"
	fi
fi

spec=project.yml
if [ -n "$team$complication" ]; then
	spec=project.local.yml
	set --
	if [ -n "$team" ]; then
		set -- "$@" -e "s/^    DEVELOPMENT_TEAM: \"\"\$/    DEVELOPMENT_TEAM: \"$team\"/"
	fi
	if [ -n "$complication" ]; then
		set -- "$@" -e "s/^        PRODUCT_BUNDLE_IDENTIFIER: $default_complication\$/        PRODUCT_BUNDLE_IDENTIFIER: $complication/"
	fi
	sed "$@" project.yml > "$spec"
	if [ -n "$team" ] && ! grep -q "^    DEVELOPMENT_TEAM: \"$team\"\$" "$spec"; then
		echo "warning: the team line in project.yml has changed, pick the Team in Xcode again" >&2
	fi
	if [ -n "$complication" ] && ! grep -q "PRODUCT_BUNDLE_IDENTIFIER: $complication\$" "$spec"; then
		echo "warning: the complication bundle id in project.yml has changed, set it in Xcode again" >&2
	fi
fi
"$xcodegen" generate --spec "$spec"

echo "team: ${team:-none}   complication: ${complication:-$default_complication}"
if [ -z "$team" ]; then
	echo "Pick your Team once in Xcode (each target, Signing & Capabilities); the next run keeps it."
fi
