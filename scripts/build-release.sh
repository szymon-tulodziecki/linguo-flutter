#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

usage() {
  cat <<'TEXT'
Build the prod APK and, unless --prod-only, the Firebase Test Lab test APKs into
dist/: Linguo-VERSION.apk, Linguo-VERSION-test-app.apk and
Linguo-VERSION-test-suite.apk. Each Gradle build is retried up to three times.

Usage: scripts/build-release.sh [--prod-only]
TEXT
}

tests=1
while [[ $# -gt 0 ]]; do
  case "$1" in
    --prod-only) tests=0 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

retry() {
  for attempt in 1 2 3; do
    "$@" && return 0
    (( attempt < 3 )) || break
    echo "Attempt $attempt failed; retrying in $(( attempt * 60 )) s" >&2
    sleep $(( attempt * 60 ))
  done
  return 1
}

defines=(
  "BENCHMARK_COMMIT=${GITHUB_SHA:-local}"
  "BENCHMARK_SUPABASE_URL=${BENCHMARK_SUPABASE_URL:-}"
  "BENCHMARK_SUPABASE_PUBLISHABLE_KEY=${BENCHMARK_SUPABASE_PUBLISHABLE_KEY:-}"
)

encoded_defines() {
  local define encoded=()
  for define in "${defines[@]}"; do
    encoded+=("$(printf '%s' "$define" | base64 -w0)")
  done
  (IFS=,; echo "${encoded[*]}")
}

assemble_tests() {
  (cd android && ./gradlew app:assembleAndroidTest \
    -Ptarget="$PWD/../integration_test/app_test.dart" \
    -Pdart-defines="$(encoded_defines)")
}

version="$(sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml)"
rm -rf dist && mkdir dist
echo "$version" > dist/VERSION

flutter pub get --enforce-lockfile
retry flutter build apk --release
cp build/app/outputs/flutter-apk/app-release.apk "dist/Linguo-$version.apk"

if (( tests )); then
  mv .env .env.release
  trap 'mv .env.release .env' EXIT
  cp .env.example .env
  retry flutter build apk --debug --target=integration_test/app_test.dart \
    "${defines[@]/#/--dart-define=}"
  retry assemble_tests
  cp build/app/outputs/apk/debug/app-debug.apk "dist/Linguo-$version-test-app.apk"
  cp build/app/outputs/apk/androidTest/debug/app-debug-androidTest.apk \
    "dist/Linguo-$version-test-suite.apk"
fi
ls -l dist
