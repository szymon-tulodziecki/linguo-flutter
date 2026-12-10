#!/usr/bin/env bash
# Build a release APK and install it over USB as an update, keeping app data.
#
# Usage: scripts/install-device.sh [--current] [--serial SERIAL]
#   --current        build the checked-out code instead of the latest origin/main
#   --serial SERIAL  device to install on when more than one is connected
set -euo pipefail

cd "$(dirname "$0")/.."

use_main=1
serial=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --current) use_main=0 ;;
    --serial) serial="${2:?--serial needs a value}"; shift ;;
    -h|--help) sed -n '2,6p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

for dir in "$HOME/Android/Sdk/platform-tools" "$HOME/develop/flutter/bin"; do
  [[ -d "$dir" ]] && PATH="$dir:$PATH"
done
for tool in adb flutter git; do
  command -v "$tool" >/dev/null || { echo "$tool not found in PATH" >&2; exit 1; }
done
[[ -f .env ]] || { echo "Missing .env; copy .env.example and fill it in" >&2; exit 1; }

if (( use_main )); then
  if [[ -n "$(git status --porcelain --untracked-files=no)" ]]; then
    echo "Uncommitted changes; commit or stash them, or pass --current" >&2
    exit 1
  fi
  git fetch --quiet origin
  git switch --quiet main
  git merge --ff-only --quiet origin/main
fi
echo "Building $(git rev-parse --abbrev-ref HEAD) @ $(git rev-parse --short HEAD)"

flutter pub get --enforce-lockfile >/dev/null
flutter build apk --release
apk=build/app/outputs/flutter-apk/app-release.apk

adb start-server >/dev/null
if [[ -z "$serial" ]]; then
  mapfile -t serials < <(adb devices | awk 'NR > 1 && $2 != "" { print $1 }')
  case ${#serials[@]} in
    0) echo "Waiting for a USB device..."; adb wait-for-usb-device
       serial="$(adb get-serialno)" ;;
    1) serial="${serials[0]}" ;;
    *) echo "Several devices connected; pass --serial: ${serials[*]}" >&2; exit 1 ;;
  esac
fi

state() { adb devices | awk -v s="$serial" '$1 == s { print $2 }'; }
if [[ "$(state)" != device ]]; then
  echo "Unlock $serial and accept \"Allow USB debugging\" (waiting up to 5 min)..."
  for _ in $(seq 100); do
    [[ "$(state)" == device ]] && break
    sleep 3
  done
  [[ "$(state)" == device ]] || { echo "$serial is $(state || echo missing)" >&2; exit 1; }
fi

adb -s "$serial" install -r "$apk"
adb -s "$serial" shell dumpsys package com.linguo.linguo \
  | grep -m1 -E 'versionName' | sed 's/^ */Installed /'
