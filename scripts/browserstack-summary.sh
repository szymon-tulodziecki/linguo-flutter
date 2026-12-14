#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

build_id="${1:?Usage: scripts/browserstack-summary.sh BUILD_ID}"
report=build/browserstack/build.json
dashboard="https://app-automate.browserstack.com/dashboard/v2/builds/$build_id"

echo "## BrowserStack devices"
echo
echo "Build [\`$build_id\`]($dashboard): **$(jq -r .status "$report")**, $(jq -r '.duration // "?"' "$report") s"
echo
echo "| Device | Android | Result | Passed | Failed | Tests | Time |"
echo "| --- | --- | --- | ---: | ---: | ---: | ---: |"
jq -r '.devices[]? as $d | $d.sessions[]? |
  "| \($d.device) | \($d.os_version) | \(.status) | \(.testcases.status.passed // 0) | \((.testcases.status.failed // 0) + (.testcases.status.error // 0) + (.testcases.status.timedout // 0)) | \(.testcases.count // 0) | \(.duration // "?") s |"' "$report"

shopt -s nullglob
sessions=(build/browserstack/sessions/*.json)
(( ${#sessions[@]} )) || exit 0
echo
echo "### Tests"
for file in "${sessions[@]}"; do
  jq -r '
    def cases: [.. | objects | select(has("name") and has("status") and (has("duration") or has("class")))];
    (cases) as $cases
    | if ($cases | length) == 0 then empty else
        "\n**\(.device // .name // "session") \(.os_version // "")**\n\n| Test | Result |\n| --- | --- |",
        ($cases[] | "| \(.name) | \(.status) |")
      end' "$file" 2>/dev/null || true
done
