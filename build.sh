#!/bin/bash
# Builds Sola Birthdays and installs it on your iPhone or Mac.
#
#   ./build.sh                  build for the iPhone and install it
#   ./build.sh --no-install     build, don't install
#   ./build.sh --install-only   don't build, install the last iPhone build
#   ./build.sh --mac            build for the Mac and copy it to /Applications (with the widget)
#   ./build.sh --sim            build for the simulator without signing (quick compile check)
#   ./build.sh --icloud         build with iCloud sync (needs a paid developer team)
#   ./build.sh --bump           raise the build number by one, before an App Store or TestFlight
#                               upload (alone it only does that; with other options it builds after)
#   ./build.sh --testflight     archive with iCloud and upload to App Store Connect: the iPhone/iPad
#                               app and the Mac app (needs the paid team and its account in Xcode)
#   ./build.sh --testflight --no-mac   only the iPhone/iPad app
#
# Environment:
#   DEVICE_ID   iPhone to install on (default: the one paired physical iPhone;
#               "xcrun devicectl list devices" shows the IDs)
#   TEAM_ID     Apple team for signing (default: SOLA_TEAM from Config/Config.xcconfig,
#               overridable in ../sola-local.xcconfig)
#   BUILD_DIR   builds and logs (default: /tmp/sola-build, shared with ../build-sola-apps.sh)
#   BUILD_NUMBER  build number for --testflight (default: date and time, YYYYMMDDHHMM, so every
#               upload gets a new, higher one; the project's own number stays as it is)
#
# For your own copy, set SOLA_TEAM and BUNDLE_ID_PREFIX in ../sola-local.xcconfig
# (see Config/Config.xcconfig). The free Personal Team can sign
# the app as long as you leave out --icloud.

APP_KEY=birthdays
NAME="Sola Birthdays"
SCHEME=SolaBirthdays
APPFILE="Sola Birthdays.app"

HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE" || exit 1
PROJECT="$SCHEME.xcodeproj"
OUT="${BUILD_DIR:-/tmp/sola-build}"   # keep out of ~/Documents, iCloud file attributes break code signing
DEVICE_APP="$OUT/$APP_KEY-device/Build/Products/Release-iphoneos/$APPFILE"
MAC_APP="$OUT/$APP_KEY-mac/Build/Products/Release/$APPFILE"

MODE=device
INSTALL=1
BUMP=0
SETTINGS=()   # build settings passed to xcodebuild
[ -n "$TEAM_ID" ] && SETTINGS+=("SOLA_TEAM=$TEAM_ID")
for arg in "$@"; do
  case "$arg" in
    --no-install)   INSTALL=0 ;;
    --install-only) MODE=install ;;
    --sim)          MODE=sim ;;
    --mac)          MODE=mac ;;
    --icloud)       SETTINGS+=("SOLA_ICLOUD=YES") ;;
    --bump)         BUMP=1 ;;
    --testflight)   MODE=testflight ;;
    --no-mac)       NOMAC=1 ;;
    -h|--help)      sed -n '2,/^$/p' "$HERE/$(basename "$0")" | sed -e '$d' -e 's/^# \{0,1\}//'; exit 0 ;;
    *)              echo "Unknown argument: $arg (see --help)"; exit 2 ;;
  esac
done

# Every upload to App Store Connect needs a higher build number (CURRENT_PROJECT_VERSION, shared
# by the app and the widget). Commit the change, so the next upload starts from it.
if [ "$BUMP" = 1 ]; then
  PBX="$PROJECT/project.pbxproj"
  OLD="$(sed -n 's/.*CURRENT_PROJECT_VERSION = \([0-9][0-9]*\);.*/\1/p' "$PBX" | sort -n | tail -1)"
  if [ -z "$OLD" ]; then
    echo "No CURRENT_PROJECT_VERSION in $PBX."
    exit 1
  fi
  NEW=$((OLD + 1))
  sed -i '' "s/CURRENT_PROJECT_VERSION = [0-9][0-9]*;/CURRENT_PROJECT_VERSION = $NEW;/" "$PBX"
  echo "Build number $OLD → $NEW (version $(sed -n 's/.*MARKETING_VERSION = \(.*\);.*/\1/p' "$PBX" | head -1))"
  [ $# = 1 ] && exit 0
fi

if [ "$MODE" = install ] && [ "$INSTALL" = 0 ]; then
  echo "--install-only and --no-install exclude each other."
  exit 2
fi
if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "xcodebuild not found. Install Xcode and open it once."
  exit 1
fi
mkdir -p "$OUT"

FAILED=0
SUMMARY=""

# step "label" logfile command...
step() {
  local label="$1" log="$2"; shift 2
  printf '%-34s' "$label …"
  if "$@" >"$log" 2>&1; then
    echo "✓"
    SUMMARY="$SUMMARY
  ✓ $label"
    return 0
  else
    echo "✗"
    grep -E 'error:' "$log" | sort -u | head -5 | sed 's/^/    /'
    if grep -q "maximum App ID limit" "$log"; then
      echo "    The free Personal Team may register only 10 new App IDs per 7 days. Wait, or sign"
      echo "    with a paid team: TEAM_ID=<team> ./build.sh, or SOLA_TEAM in ../sola-local.xcconfig."
    fi
    echo "    Log: $log"
    SUMMARY="$SUMMARY
  ✗ $label"
    FAILED=1
    return 1
  fi
}

# Sets DEVICE_ID to the only paired physical iPhone unless it is already set.
find_device() {
  [ -n "$DEVICE_ID" ] && return 0
  local json
  json="$(mktemp)"
  xcrun devicectl list devices --quiet --json-output "$json" >/dev/null 2>&1
  DEVICE_ID="$(/usr/bin/python3 -I - "$json" <<'PY'
import json, sys
try:
    devices = json.load(open(sys.argv[1]))["result"]["devices"]
except Exception:
    devices = []
phones = [d for d in devices
          if d["hardwareProperties"].get("reality") == "physical"
          and d["hardwareProperties"].get("platform") == "iOS"
          and d["connectionProperties"].get("pairingState") == "paired"]
if len(phones) == 1:
    print(phones[0]["hardwareProperties"]["udid"])
PY
)"
  rm -f "$json"
  if [ -z "$DEVICE_ID" ]; then
    echo "Found no paired iPhone, or more than one. Pick one with DEVICE_ID=<id> ./build.sh"
    xcrun devicectl list devices
    return 1
  fi
}

install_device() {
  if [ ! -d "$DEVICE_APP" ]; then
    echo "$NAME: no iPhone build in $OUT, build first."
    SUMMARY="$SUMMARY
  ✗ $NAME on the iPhone (no build)"
    FAILED=1
    return 1
  fi
  find_device || { FAILED=1; return 1; }
  step "$NAME on the iPhone" "$OUT/$APP_KEY-install.log" \
    xcrun devicectl device install app --device "$DEVICE_ID" "$DEVICE_APP"
}

install_mac() {
  if [ ! -d "$MAC_APP" ]; then
    echo "$NAME: no Mac build in $OUT, build first."
    FAILED=1
    return 1
  fi
  # Quit a running copy first, so the new one (and its widget) is the one that runs.
  osascript -e "quit app \"$NAME\"" >/dev/null 2>&1
  step "$NAME in /Applications" "$OUT/$APP_KEY-mac-install.log" \
    ditto "$MAC_APP" "/Applications/$APPFILE"
}

# testflight_upload "label" key destination: archive and upload one platform.
testflight_upload() {
  local label="$1" key="$2" destination="$3"
  local archive="$OUT/$APP_KEY-$key.xcarchive"
  rm -rf "$archive" "$OUT/$APP_KEY-$key-export"
  step "$NAME ($label, archive)" "$OUT/$APP_KEY-$key-archive.log" \
    xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
      -destination "$destination" -archivePath "$archive" -allowProvisioningUpdates \
      "${SETTINGS[@]}" SOLA_ICLOUD=YES CURRENT_PROJECT_VERSION="$BUILD_NUMBER" archive || return 1
  step "$NAME ($label) to App Store Connect" "$OUT/$APP_KEY-$key-upload.log" \
    xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$HERE/Config/ExportOptions-TestFlight.plist" \
      -exportPath "$OUT/$APP_KEY-$key-export" -allowProvisioningUpdates "${AUTH[@]}"
}

START=$(date +%s)
case "$MODE" in
  testflight)
    BUILD_NUMBER="${BUILD_NUMBER:-$(date +%Y%m%d%H%M)}"
    AUTH=()
    # The account signed in to Xcode uploads, unless ASC_KEY_PATH names a key on purpose. Cloud
    # signing needs a key with the Admin role; an App Manager key fails with a permission error.
    if [ -n "$ASC_KEY_ID" ] && [ -n "$ASC_ISSUER_ID" ] && [ -f "$ASC_KEY_PATH" ]; then
      AUTH=(-authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID" -authenticationKeyPath "$ASC_KEY_PATH")
    fi
    echo "Build $BUILD_NUMBER"
    testflight_upload "iPhone, iPad" ios 'generic/platform=iOS'
    [ "$NOMAC" = 1 ] || testflight_upload "Mac" mac 'generic/platform=macOS'
    ;;
  install)
    install_device
    ;;
  sim)
    step "$NAME (simulator)" "$OUT/$APP_KEY-sim.log" \
      xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Debug \
        -destination 'generic/platform=iOS Simulator' -derivedDataPath "$OUT/$APP_KEY-sim" \
        CODE_SIGNING_ALLOWED=NO "${SETTINGS[@]}" build
    ;;
  mac)
    if step "$NAME (Mac)" "$OUT/$APP_KEY-mac.log" \
        xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
          -destination 'generic/platform=macOS' -derivedDataPath "$OUT/$APP_KEY-mac" \
          -allowProvisioningUpdates "${SETTINGS[@]}" build; then
      [ "$INSTALL" = 1 ] && install_mac
    fi
    ;;
  device)
    if step "$NAME (iPhone)" "$OUT/$APP_KEY-device.log" \
        xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
          -destination 'generic/platform=iOS' -derivedDataPath "$OUT/$APP_KEY-device" \
          -allowProvisioningUpdates "${SETTINGS[@]}" build; then
      [ "$INSTALL" = 1 ] && install_device
    fi
    ;;
esac

echo
echo "Done in $(( $(date +%s) - START )) s:$SUMMARY"
exit $FAILED
