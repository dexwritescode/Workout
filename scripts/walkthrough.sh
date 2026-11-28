#!/usr/bin/env bash
# Runs the app walkthrough (WorkoutUITests/WalkthroughUITests) on each device, then exports
# every screenshot and the accessibility audit to build/walkthrough/<device>/ plus one
# build/walkthrough/index.html to page through them.
#
#   make walkthrough                                  # both devices, all passes
#   DEVICES="iPhone 17e" make walkthrough             # one device
#   ONLY=WorkoutUITests/WalkthroughUITests/test1_FullJourney make walkthrough
set -uo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

OUT=build/walkthrough
DEVICES="${DEVICES:-iPhone 18 Pro Max|iPhone 17e}"
ONLY="${ONLY:-WorkoutUITests/WalkthroughUITests}"

rm -rf "$OUT"
mkdir -p "$OUT"
IFS='|' read -ra devices <<< "$DEVICES"
status=0

for device in "${devices[@]}"; do
  slug="${device// /-}"
  echo "▶ Walkthrough on $device"
  # TEST_RUNNER_-prefixed variables reach the test runner with the prefix stripped.
  TEST_RUNNER_WALKTHROUGH=1 xcodebuild test \
    -project Workout.xcodeproj -scheme Workout \
    -destination "platform=iOS Simulator,name=$device" \
    -only-testing:"$ONLY" \
    -parallel-testing-enabled NO \
    -resultBundlePath "$OUT/$slug.xcresult" \
    CODE_SIGNING_ALLOWED=NO > "$OUT/$slug.log" 2>&1 || status=1
  rg 'error: |Test Case .* (passed|failed)|Executed [0-9]+ test' "$OUT/$slug.log" | tail -40

  xcrun xcresulttool export attachments --path "$OUT/$slug.xcresult" --output-path "$OUT/$slug" > /dev/null
  # One audit.txt per device: the per-pass audit attachments, concatenated.
  jq -r '.[].attachments[] | select(.exportedFileName | endswith(".txt")) | .exportedFileName' \
    "$OUT/$slug/manifest.json" | while read -r f; do cat "$OUT/$slug/$f"; echo; done > "$OUT/$slug/audit.txt"
done

# Contact sheet: every screenshot in order, grouped by device and pass.
{
  echo '<!doctype html><meta charset="utf-8"><title>Walkthrough</title>'
  echo '<style>body{background:#111;color:#ddd;font:14px -apple-system,sans-serif;margin:16px}
  .g{display:flex;flex-wrap:wrap;gap:12px}figure{margin:0;width:220px}img{width:220px;border:1px solid #333;border-radius:8px}
  figcaption{font-size:12px;padding:4px 0}h2{margin-top:32px}a{color:#ff8c32}</style>'
  for device in "${devices[@]}"; do
    slug="${device// /-}"
    [ -f "$OUT/$slug/manifest.json" ] || continue
    echo "<h1>$device</h1><p><a href=\"$slug/audit.txt\">accessibility audit</a> · <a href=\"$slug.log\">log</a></p>"
    jq -r --arg d "$slug" '.[] | "<h2>\(.testIdentifier)</h2><div class=g>" +
      ([.attachments[] | select(.exportedFileName | endswith(".png"))]
        | sort_by(.suggestedHumanReadableName)
        | map("<figure><a href=\"\($d)/\(.exportedFileName)\"><img loading=lazy src=\"\($d)/\(.exportedFileName)\"></a><figcaption>\(.suggestedHumanReadableName | sub("_[0-9]+_[0-9A-F-]+\\.png$"; ""))</figcaption></figure>")
        | join("")) + "</div>"' "$OUT/$slug/manifest.json"
  done
} > "$OUT/index.html"

echo "Screenshots: $OUT/index.html"
exit $status
