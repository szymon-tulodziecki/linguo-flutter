#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

usage() {
  cat <<'TEXT'
Run the integration tests on a USB-connected device, then put a release build back.

Usage: scripts/device-test.sh [--serial SERIAL] [layout|reader|flow|all]
  layout  screen checks with sample data, no network
  reader  add three generated EPUBs, read, enlarge text, catch words, quiz
  flow    read, save, translate and review against Supabase as a throwaway guest
  all     all three (default)
Screenshots are saved to build/device-screenshots/.
TEXT
}

serial=""
suite=all
while [[ $# -gt 0 ]]; do
  case "$1" in
    --serial) serial="${2:?--serial needs a value}"; shift ;;
    layout|reader|flow|all) suite="$1" ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

for dir in "$HOME/Android/Sdk/platform-tools" "$HOME/develop/flutter/bin"; do
  [[ -d "$dir" ]] && PATH="$dir:$PATH"
done
for tool in adb flutter; do
  command -v "$tool" >/dev/null || { echo "$tool not found in PATH" >&2; exit 1; }
done

if [[ -z "$serial" ]]; then
  mapfile -t serials < <(adb devices | awk 'NR > 1 && $2 == "device" { print $1 }')
  case ${#serials[@]} in
    1) serial="${serials[0]}" ;;
    0) echo "No authorized device; unlock it and allow USB debugging" >&2; exit 1 ;;
    *) echo "Several devices connected; pass --serial: ${serials[*]}" >&2; exit 1 ;;
  esac
fi

case "$suite" in
  layout) targets=(integration_test/layout.dart) ;;
  reader) targets=(integration_test/reader_flow.dart) ;;
  flow) targets=(integration_test/study_flow.dart) ;;
  all) targets=(integration_test/layout.dart integration_test/reader_flow.dart integration_test/study_flow.dart) ;;
esac

restore() {
  echo "Reinstalling the release build"
  flutter build apk --release >/dev/null
  adb -s "$serial" install -r build/app/outputs/flutter-apk/app-release.apk >/dev/null
}
trap restore EXIT

rm -rf build/device-screenshots
status=0
for target in "${targets[@]}"; do
  echo "Running $target on $serial"
  adb -s "$serial" shell input keyevent KEYCODE_WAKEUP
  timeout "${DEVICE_TEST_TIMEOUT:-300}" flutter drive --no-pub -d "$serial" \
    --driver=integration_test/driver.dart --target="$target" || {
    echo "$target failed or took longer than ${DEVICE_TEST_TIMEOUT:-300} s" >&2
    status=1
  }
done
echo "Screenshots: build/device-screenshots/"
exit "$status"
