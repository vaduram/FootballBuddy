#!/usr/bin/env bash
# usage: bash scripts/ui-tests.sh [iphone|watch|all] [test class or class/test]...
# Taps through the apps in the simulator (docs/UI_TESTS.md) and writes ui-test-results/report/report.md with a picture of every
# failure and of the main screens, plus ui-test-results/FootballBuddy-ui-tests.zip with the same.
#   bash scripts/ui-tests.sh                        both apps
#   bash scripts/ui-tests.sh iphone CheckInTests    one class
# It never touches the app or the data on a real iPhone or watch. Exit code 1 when a test failed.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

which=${1:-all}
shift || true
case "$which" in
	iphone) apps="iphone" ;;
	watch) apps="watch" ;;
	all) apps="iphone watch" ;;
	*) sed -n '2,7p' "$0"; exit 2 ;;
esac

project=FootballBuddy.xcodeproj
if ! grep -q iOSAppUITests "$project/project.pbxproj" 2>/dev/null; then
	echo "The Xcode project does not have the UI tests yet. Run first: bash scripts/mac-update.sh" >&2
	exit 2
fi

out=ui-test-results
report=$out/report
rm -rf "$out"
mkdir -p "$report"
rc=0
results=""

for app in $apps; do
	if [ "$app" = iphone ]; then scheme=iOSAppUITests; device=iPhone; else scheme=WatchAppUITests; device="Apple Watch"; fi
	if ! udid=$(bash scripts/sim-udid.sh "$device" 2>/dev/null) || [ -z "$udid" ]; then
		echo "No $device simulator. Add one in Xcode: Settings > Components, then Window > Devices and Simulators." >&2
		rc=1
		continue
	fi
	xcrun simctl boot "$udid" 2>/dev/null || true
	xcrun simctl bootstatus "$udid" -b >/dev/null
	# simctl boots without a window; on a Mac someone sits at, show the taps.
	[ -n "${CI:-}" ] || open -a Simulator --args -CurrentDeviceUDID "$udid" || true
	# The software keyboard, which the tests type on, hides while a hardware keyboard is connected.
	[ -z "${CI:-}" ] || defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false 2>/dev/null || true

	only=()
	for name in "$@"; do only+=("-only-testing:$scheme/$name"); done
	echo "=== $scheme on $device $udid"
	echo "Building the app first. Nothing more is printed until the first test ends, on the first run that takes several minutes."
	echo "To watch it, in a second Terminal window: tail -f $PWD/$out/$app.log"
	# On GitHub a query sometimes times out while the simulator still warms up: a failed test runs once more there, and the
	# report names every test that needed it.
	again=()
	[ -z "${CI:-}" ] || again=(-retry-tests-on-failure -test-iterations 2)
	# A slow Mac sometimes boots the simulator and Xcode still does not see it; the next try does.
	for try in 1 2 3; do
		rm -rf "$out/$app.xcresult"
		xcodebuild -project "$project" -scheme "$scheme" -destination "id=$udid" -derivedDataPath build-ui \
			-resultBundlePath "$out/$app.xcresult" -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO \
			${again[@]+"${again[@]}"} ${only[@]+"${only[@]}"} test 2>&1 | tee "$out/$app.log" \
			| grep --line-buffered -E "error:|Test Case .*(passed|failed)|\*\* TEST|\*\* BUILD|Executed "
		code=${PIPESTATUS[0]}
		grep -q "Unable to find a device matching" "$out/$app.log" || break
		echo "Xcode did not see the simulator (try $try of 3)."
	done
	[ "$code" -eq 0 ] || rc=1
	results="$results $app"
done

# shellcheck disable=SC2086 # a list of words
python3 scripts/ui-test-report.py "$out" $results || rc=1
(cd "$report" && zip -qr ../FootballBuddy-ui-tests.zip .)
echo
echo "Report: $PWD/$report/report.md"
echo "To hand over: $PWD/$out/FootballBuddy-ui-tests.zip"
exit $rc
