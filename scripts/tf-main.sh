#!/usr/bin/env bash
# usage: bash tf-main.sh [team ID] [--external]
# On the Mac: uploads what is on main to TestFlight. Without --external only for internal testers; with it also for
# external testers and the App Store: no Overpass pitch search, and iOSApp/AppLinks.swift needs both addresses.
# Works in its own folder ~/FootballBuddy-main, which is reset to origin/main on every run; the identifier registered
# with Apple is written only there. The team ID is needed once, scripts/mac-update.sh keeps it in ~/.footballbuddy-signing.
set -euo pipefail

old=com.martin.footballbuddy
new=app.footballbuddy.player
repo="$HOME/FootballBuddy"
work="$HOME/FootballBuddy-main"
saved="$HOME/.footballbuddy-signing"
trap 'echo "STOPPED: nothing more was done. Send the lines above." >&2' ERR

team=""
internal=true
for argument in "$@"; do
	case "$argument" in
		--external) internal=false ;;
		*) team=$argument ;;
	esac
done
store=YES
if [ "$internal" = true ]; then store=NO; fi
complication=""
if [ -f "$saved" ]; then
	if [ -z "$team" ]; then team=$(awk -F= '$1 == "team" { print $2 }' "$saved"); fi
	complication=$(awk -F= '$1 == "complication" { print $2 }' "$saved")
fi
if ! [[ "$team" =~ ^[A-Z0-9]{10}$ ]]; then
	echo "Add the team ID: bash tf-main.sh ABCDE12345" >&2
	exit 1
fi
case "$complication" in
	"$new".watchkitapp.*) ;;
	*) complication="$new.watchkitapp.complication" ;;
esac

git -C "$repo" fetch -q origin main
if [ ! -d "$work" ]; then
	git -C "$repo" worktree prune
	git -C "$repo" worktree add -q --detach "$work" origin/main
fi
cd "$work"
git checkout -q --force --detach origin/main
echo "main: $(git log -1 --format='%h %s')"
if [ "$store" = YES ]; then
	for link in privacyPolicy support; do
		if ! grep -Eq "static let $link: URL\\? = URL\\(string: \"(https://|mailto:)[^\"]+\"\\)" iOSApp/AppLinks.swift; then
			echo "AppLinks.$link has no address yet, external testers need it" >&2
			exit 1
		fi
	done
fi

export OLD="$old" NEW="$new" COMPLICATION="$complication"
git grep -lzF "$old" | xargs -0 perl -pi -e 's/\Q$ENV{OLD}\E/$ENV{NEW}/g'
perl -pi -e 's/^(\s+PRODUCT_BUNDLE_IDENTIFIER: )\S+\.watchkitapp\.complication(?=\s*$)/$1$ENV{COMPLICATION}/' project.yml
if git grep -qF "$old"; then echo "the old identifier is still somewhere" >&2; exit 1; fi

xcodegen=$(command -v xcodegen || true)
if [ -z "$xcodegen" ]; then xcodegen="$HOME/xcodegen-dist/xcodegen/bin/xcodegen"; fi
if [ ! -x "$xcodegen" ]; then
	echo "XcodeGen is missing: run bash scripts/mac-update.sh in $repo once, it downloads it" >&2
	exit 1
fi
"$xcodegen" generate --spec project.yml

number=$(date -u +%Y%m%d.%H%M)
out=build/testflight
archive=$out/FootballBuddy.xcarchive
mkdir -p "$out"
echo "Building $number (this takes several minutes)"
xcodebuild -quiet -project FootballBuddy.xcodeproj -scheme iOSApp -configuration Release \
	-destination 'generic/platform=iOS' -archivePath "$archive" -derivedDataPath build \
	-allowProvisioningUpdates "DEVELOPMENT_TEAM=$team" "CURRENT_PROJECT_VERSION=$number" \
	"FOOTBALLBUDDY_APP_STORE=$store" archive

app=$archive/Products/Applications/iOSApp.app
for bundle in "$app" "$app/PlugIns/iOSWidgets.appex" "$app/Watch/WatchApp.app" "$app/Watch/WatchApp.app/PlugIns/WatchComplication.appex"; do
	id=$(plutil -extract CFBundleIdentifier raw "$bundle/Info.plist")
	build=$(plutil -extract CFBundleVersion raw "$bundle/Info.plist")
	echo "$id ($build)"
	if [ "$build" != "$number" ]; then echo "the build number is not $number in $bundle" >&2; exit 1; fi
done

if [ "$(plutil -extract FootballBuddyStore raw "$app/Info.plist")" != "$store" ]; then
	echo "FootballBuddyStore is not $store" >&2
	exit 1
fi

cat > "$out/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key>
	<string>app-store-connect</string>
	<key>destination</key>
	<string>upload</string>
	<key>signingStyle</key>
	<string>automatic</string>
	<key>teamID</key>
	<string>$team</string>
	<key>manageAppVersionAndBuildNumber</key>
	<false/>
	<key>testFlightInternalTestingOnly</key>
	<$internal/>
</dict>
</plist>
PLIST
xcodebuild -exportArchive -archivePath "$archive" -exportPath "$out/export" \
	-exportOptionsPlist "$out/ExportOptions.plist" -allowProvisioningUpdates
echo "UPLOADED $number. It appears in App Store Connect, TestFlight, once Apple has processed it."
