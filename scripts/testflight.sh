#!/usr/bin/env bash
# usage: bash scripts/testflight.sh [--team ABCDE12345] [--app-store] [--community] [--plus-test] [--check]
# On the Mac: takes the newest version of this branch, builds, signs and uploads it to App Store Connect (docs/TESTFLIGHT.md).
#   --team       the paid team's ID, only the first time; mac-update.sh remembers it
#   --app-store  a build that may go to external testers and the App Store; without it only to internal testers.
#                It never asks the Overpass server, has no kick data folder, and uploading it needs the support address in iOSApp/AppLinks.swift
#   --community  switches the community on: players who agree share through CloudKit (docs/COMMUNITY.md)
#   --plus-test  internal testers can switch the app to "without Plus" in Me (docs/PLUS.md); without it nothing shows Plus
#   --check      an unsigned archive of what is here, nothing is uploaded (CI)
# The build number is the UTC date and time: App Store Connect refuses a number it has seen.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

team=""
internal=true
check=false
community=NO
plustest=false
while [ $# -gt 0 ]; do
	case "$1" in
		--team) team=${2:-}; shift ;;
		--app-store) internal=false ;;
		--community) community=YES ;;
		--plus-test) plustest=true ;;
		--check) check=true ;;
		*) sed -n '2,10p' "scripts/testflight.sh" >&2; exit 1 ;;
	esac
	shift
done

saved="$HOME/.footballbuddy-signing"
out=build/testflight
archive=$out/FootballBuddy.xcarchive
number=$(date -u +%Y%m%d.%H%M)
tester=NO
store=YES
if [ "$internal" = true ]; then store=NO; fi
if [ "$plustest" = true ]; then
	if [ "$internal" != true ]; then echo "--plus-test is only for internal testers, not with --app-store" >&2; exit 1; fi
	tester=YES
fi
mkdir -p "$out"

if [ "$check" = true ]; then
	signing=(CODE_SIGNING_ALLOWED=NO)
else
	if [ -n "$team" ] && ! [[ "$team" =~ ^[A-Z0-9]{10}$ ]]; then
		echo "The team ID has 10 letters and digits: developer.apple.com/account, Membership details" >&2
		exit 1
	fi
	TEAM="$team" bash scripts/mac-update.sh
	if [ "$store" = YES ] && ! grep -Eq 'static let support: URL\? = URL\(string: "(https://|mailto:)[^"]+"\)' iOSApp/AppLinks.swift; then
		echo "No support address yet: the owner sets AppLinks.support in iOSApp/AppLinks.swift, then commit and push (docs/TESTFLIGHT.md)" >&2
		exit 1
	fi
	team=$(awk -F= '$1 == "team" { print $2 }' "$saved")
	if [ -z "$team" ]; then
		echo "No team yet: bash scripts/testflight.sh --team <team ID>" >&2
		exit 1
	fi
	signing=(-allowProvisioningUpdates "DEVELOPMENT_TEAM=$team")
fi

echo "Building $number (this takes several minutes)"
xcodebuild -quiet -project FootballBuddy.xcodeproj -scheme iOSApp -configuration Release \
	-destination 'generic/platform=iOS' -archivePath "$archive" -derivedDataPath build \
	"CURRENT_PROJECT_VERSION=$number" "FOOTBALLBUDDY_TESTER=$tester" "FOOTBALLBUDDY_COMMUNITY=$community" "FOOTBALLBUDDY_APP_STORE=$store" "${signing[@]}" archive

app=$archive/Products/Applications/iOSApp.app
for bundle in "$app" "$app/PlugIns/iOSWidgets.appex" "$app/Watch/WatchApp.app" "$app/Watch/WatchApp.app/PlugIns/WatchComplication.appex"; do
	id=$(plutil -extract CFBundleIdentifier raw "$bundle/Info.plist")
	build=$(plutil -extract CFBundleVersion raw "$bundle/Info.plist")
	echo "$id ($build)"
	if [ "$build" != "$number" ]; then echo "the build number is not $number in $bundle" >&2; exit 1; fi
done
if [ "$(plutil -extract FootballBuddyTester raw "$app/Info.plist")" != "$tester" ]; then
	echo "FootballBuddyTester is not $tester" >&2
	exit 1
fi
if [ "$(plutil -extract FootballBuddyCommunity raw "$app/Info.plist")" != "$community" ]; then
	echo "FootballBuddyCommunity is not $community" >&2
	exit 1
fi
if [ "$(plutil -extract FootballBuddyStore raw "$app/Info.plist")" != "$store" ]; then
	echo "FootballBuddyStore is not $store" >&2
	exit 1
fi
manifest=iOSApp
if [ "$community" = YES ]; then manifest=iOSAppCommunity; fi
if ! diff <(plutil -convert json -o - "$app/PrivacyInfo.xcprivacy") <(plutil -convert json -o - "PrivacyManifests/$manifest/PrivacyInfo.xcprivacy"); then
	echo "the app does not carry the privacy manifest of $manifest" >&2
	exit 1
fi
if [ "$check" = true ]; then echo "Archive is fine, nothing was uploaded"; exit 0; fi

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
echo "Uploaded $number. It appears in App Store Connect, TestFlight, once Apple has processed it."
