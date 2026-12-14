#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

usage() {
  cat <<'TEXT'
Upload the debug app and its integration test suite to BrowserStack App
Automate, run them on real devices and wait for the result.

Usage: scripts/browserstack-run.sh [--build]
  --build  build both APKs from integration_test/app_test.dart first
Needs BROWSERSTACK_USERNAME and BROWSERSTACK_ACCESS_KEY. DEVICES is a
comma-separated device list; APP_APK and SUITE_APK point at prebuilt APKs;
BROWSERSTACK_TIMEOUT caps the wait in seconds.
The build and a Markdown summary are saved to build/browserstack/.
TEXT
}

build=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --build) build=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

: "${BROWSERSTACK_USERNAME:?Set BROWSERSTACK_USERNAME}"
: "${BROWSERSTACK_ACCESS_KEY:?Set BROWSERSTACK_ACCESS_KEY}"
api="${API:-https://api-cloud.browserstack.com/app-automate/flutter-integration-tests/v2/android}"
devices="${DEVICES:-Google Pixel 8-14.0,Samsung Galaxy S23-13.0,Samsung Galaxy Tab S9-13.0}"
timeout="${BROWSERSTACK_TIMEOUT:-2400}"
app="${APP_APK:-build/app/outputs/apk/debug/app-debug.apk}"
suite="${SUITE_APK:-build/app/outputs/apk/androidTest/debug/app-debug-androidTest.apk}"
for tool in curl jq; do
  command -v "$tool" >/dev/null || { echo "$tool not found in PATH" >&2; exit 1; }
done

if (( build )); then
  flutter build apk --debug --target=integration_test/app_test.dart
  (cd android && ./gradlew app:assembleAndroidTest -Ptarget="$PWD/../integration_test/app_test.dart")
fi
for file in "$app" "$suite"; do
  [[ -f "$file" ]] || { echo "Missing $file; pass --build" >&2; exit 1; }
done

call() {
  curl --fail-with-body --silent --show-error \
    -u "$BROWSERSTACK_USERNAME:$BROWSERSTACK_ACCESS_KEY" "$@"
}

echo "Uploading the app and the test suite"
app_url="$(call -X POST "$api/app" -F "file=@$app" | jq -er .app_url)"
suite_url="$(call -X POST "$api/test-suite" -F "file=@$suite" | jq -er .test_suite_url)"

request="$(jq -n --arg app "$app_url" --arg suite "$suite_url" --arg devices "$devices" \
  '{app: $app, testSuite: $suite, project: "Linguo",
    devices: ($devices | split(",") | map(gsub("^ +| +$"; "")))}')"
build_id="$(call -X POST "$api/build" -H 'Content-Type: application/json' -d "$request" | jq -er .build_id)"
echo "Build $build_id on: $devices"
echo "Dashboard: https://app-automate.browserstack.com/dashboard"

mkdir -p build/browserstack
deadline=$(( SECONDS + timeout ))
while :; do
  call "$api/builds/$build_id" > build/browserstack/build.json
  status="$(jq -r .status build/browserstack/build.json)"
  case "$status" in
    queued|running|null|"") ;;
    *) break ;;
  esac
  if (( SECONDS > deadline )); then
    echo "Build $build_id still $status after $timeout s" >&2
    exit 1
  fi
  sleep 30
done

report=build/browserstack/build.json
mkdir -p build/browserstack/sessions
for session in $(jq -r '.devices[]?.sessions[]?.id // empty' "$report"); do
  call "$api/builds/$build_id/sessions/$session" \
    > "build/browserstack/sessions/$session.json" 2>/dev/null || true
done
scripts/browserstack-summary.sh "$build_id" > build/browserstack/summary.md
cat build/browserstack/summary.md
echo "Build $build_id finished: $status"
jq -e '[.devices[]?.sessions[]?] as $runs
  | ($runs | length) > 0
  and all($runs[]; .status == "passed" and (.testcases.count // 0) > 0)' "$report" >/dev/null
