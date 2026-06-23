#!/bin/bash
# Capture all 8 App Store screenshots from the DEBUG screenshot harness, then
# composite them into captioned frames.
#
#   bash marketing/capture.sh
#
# Requires: the app built for the "iPhone 16 Pro Max" simulator, Python + Pillow.
set -e

SIM="iPhone 16 Pro Max"
BID="com.hackerbank.DiscoverCanadaPrep"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/marketing/images"
mkdir -p "$OUT"

echo "Building for $SIM…"
xcodebuild -project "$ROOT/DiscoverCanadaPrep.xcodeproj" -scheme DiscoverCanadaPrep \
  -destination "platform=iOS Simulator,name=$SIM" -configuration Debug build >/dev/null

xcrun simctl boot "$SIM" 2>/dev/null || true
sleep 5
APP=$(find ~/Library/Developer/Xcode/DerivedData/DiscoverCanadaPrep-*/Build/Products/Debug-iphonesimulator \
  -maxdepth 1 -name "DiscoverCanadaPrep.app" -type d | head -1)
xcrun simctl uninstall "$SIM" "$BID" 2>/dev/null || true
xcrun simctl install "$SIM" "$APP"

routes=(home mock explained parts cards match facts study)
i=1
for r in "${routes[@]}"; do
  n=$(printf "%02d" $i)
  xcrun simctl terminate "$SIM" "$BID" 2>/dev/null || true
  sleep 0.5
  SIMCTL_CHILD_SCREENSHOT_ROUTE="$r" xcrun simctl launch "$SIM" "$BID" >/dev/null
  sleep 3
  xcrun simctl io "$SIM" screenshot "$OUT/$n.png" >/dev/null && echo "captured $n ($r)"
  i=$((i+1))
done
xcrun simctl terminate "$SIM" "$BID" 2>/dev/null || true

echo "Compositing captioned frames…"
python3 "$ROOT/marketing/make_screenshots.py"
echo "Done → marketing/out-01.png … out-08.png (upload these)."
