#!/bin/bash
# Takes the iPhone and iPad App Store screenshots of the list (-1) and a birthday (-2) in the
# simulator, in German and English, with the made-up birthdays from DemoData.swift.
#
#   appstore/screenshots.sh            both languages
#   appstore/screenshots.sh de         one language
#
# Writes appstore/screenshots/<de-DE|en-US>/{iphone,ipad}-{1,2}.png and the 6.3" iPhone versions
# (iphone63-*, scaled down), without alpha channel. iphone-3 (settings) is taken by hand.
# The simulators' system language is switched to match, so the iPad status bar fits.
#
# Environment:
#   IPHONE, IPAD   simulator names (default: iPhone 18 Pro Max, iPad Pro 13-inch (M5))

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(dirname "$HERE")"
IPHONE="${IPHONE:-iPhone 18 Pro Max}"
IPAD="${IPAD:-iPad Pro 13-inch (M5)}"
BUNDLE=eu.fiddlehead.sola.birthdays
OUT="${BUILD_DIR:-/tmp/sola-build}"
APP="$OUT/birthdays-shots/Build/Products/Debug-iphonesimulator/Sola Birthdays.app"
LANGS=("${@:-de}")
[ $# -eq 0 ] && LANGS=(de en)

echo "Building …"
xcodebuild -project "$ROOT/SolaBirthdays.xcodeproj" -scheme SolaBirthdays -configuration Debug \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath "$OUT/birthdays-shots" \
  CODE_SIGNING_ALLOWED=NO build >"$OUT/birthdays-shots.log" 2>&1 \
  || { echo "Build failed, see $OUT/birthdays-shots.log"; exit 1; }

wait_s() { local t=$(( $(date +%s) + $1 )); until [ "$(date +%s)" -ge "$t" ]; do /bin/sleep 0.5; done; }

# shoot device lang kind
shoot() {
  local device="$1" lang="$2" kind="$3"
  local locale; [ "$lang" = de ] && locale=de_DE || locale=en_US
  local dir="$HERE/screenshots/${locale/_/-}"
  local args=(-AppleLanguages "($lang)" -AppleLocale "$locale" -demoNoBanner YES)
  mkdir -p "$dir"
  echo "$device, $lang"
  # The system language decides the iPad status bar; it takes effect after a reboot.
  xcrun simctl shutdown "$device" 2>/dev/null
  xcrun simctl boot "$device" 2>/dev/null
  xcrun simctl bootstatus "$device" -b >/dev/null
  xcrun simctl spawn "$device" defaults write -g AppleLanguages -array "$lang"
  xcrun simctl spawn "$device" defaults write -g AppleLocale "$locale"
  xcrun simctl shutdown "$device"
  xcrun simctl boot "$device"
  xcrun simctl bootstatus "$device" -b >/dev/null
  xcrun simctl ui "$device" appearance light
  xcrun simctl status_bar "$device" override --time 9:41 --dataNetwork wifi --wifiMode active \
    --wifiBars 3 --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100
  xcrun simctl uninstall "$device" "$BUNDLE" 2>/dev/null
  xcrun simctl install "$device" "$APP"

  xcrun simctl launch "$device" "$BUNDLE" "${args[@]}" -demoData YES >/dev/null; wait_s 5
  xcrun simctl io "$device" screenshot --type=png "$dir/$kind-1.png" >/dev/null 2>&1
  xcrun simctl terminate "$device" "$BUNDLE"
  xcrun simctl launch "$device" "$BUNDLE" "${args[@]}" -demoOpen 2 >/dev/null; wait_s 5
  xcrun simctl io "$device" screenshot --type=png "$dir/$kind-2.png" >/dev/null 2>&1
  xcrun simctl terminate "$device" "$BUNDLE"
  xcrun simctl status_bar "$device" clear
  if [ "$kind" = iphone ]; then
    for n in 1 2; do sips -z 2622 1206 "$dir/iphone-$n.png" --out "$dir/iphone63-$n.png" >/dev/null; done
  fi
}

for lang in "${LANGS[@]}"; do
  shoot "$IPHONE" "$lang" iphone
  shoot "$IPAD" "$lang" ipad
done
# The simulator saves PNGs with an alpha channel, which App Store Connect rejects.
swift "$ROOT/tools/noalpha.swift" "$HERE"/screenshots/*/*.png
echo "Done: $HERE/screenshots"
