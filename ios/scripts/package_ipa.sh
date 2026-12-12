#!/bin/zsh
# Builds Henge-Xcode for iOS and writes ~/Desktop/Henge-Xcode.ipa.
# Requires: macOS with Xcode, xcodegen (brew install xcodegen).
#
#   ios/scripts/fetch_deps.sh    # optional: StikJIT for TXM JIT on iOS 27
#   make ios-lib                 # builds build/ios/libhengevm.a
#   ios/scripts/package_ipa.sh   # unsigned build, then signs ad hoc
#
set -e
IOS="$(cd "$(dirname "$0")/.." && pwd)"
ROOT="$(cd "$IOS/.." && pwd)"
OUT="${HENGE_IPA_OUT:-$HOME/Desktop/Henge-Xcode.ipa}"

[ -d "$IOS/deps" ] || mkdir -p "$IOS/deps"

# Build the arm64 iOS static library (libhengevm.a) that the app links.
make -C "$ROOT" ios-lib

cd "$IOS"

# Generate the Xcode project from project.yml.
if command -v xcodegen >/dev/null 2>&1; then
    xcodegen generate >/dev/null
else
    echo "xcodegen not found: install with 'brew install xcodegen'" >&2
    exit 1
fi

DD="$IOS/build/DerivedData"
mkdir -p "$IOS/build"

xcodebuild -project Henge-Xcode.xcodeproj -scheme "Henge-Xcode" -configuration Release -sdk iphoneos \
    -destination 'generic/platform=iOS' \
    -derivedDataPath "$DD" \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
    build > "$DD.buildlog" 2>&1 || {
    echo "==> xcodebuild failed; last 80 lines of build log:" >&2
    tail -80 "$DD.buildlog" >&2
    echo "==> the build failed; nothing packaged" >&2
    exit 1
}

APP="$DD/Build/Products/Release-iphoneos/Henge-Xcode.app"
if [ ! -d "$APP" ]; then
    echo "==> app bundle not found at $APP" >&2
    exit 1
fi

STAGE="$(mktemp -d "$DD/stage.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$STAGE/Payload"
cp -R "$APP" "$STAGE/Payload/"

ENT="$STAGE/entitlements.plist"
cp "$IOS/../Henge.entitlements" "$ENT" 2>/dev/null || cp "$IOS/Henge/Henge.entitlements" "$ENT"

SAPP="$STAGE/Payload/Henge-Xcode.app"
plutil -insert HengeBuildCommit -string "$(git -C "$ROOT" rev-parse --short=12 HEAD 2>/dev/null || echo unknown)" "$SAPP/Info.plist"
plutil -insert HengeBuildDate -string "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$SAPP/Info.plist"

# Sign everything ad hoc.
sign() { codesign --force --sign - --timestamp=none "$@"; }
set +o nomatch
for fw in "$SAPP"/Frameworks/*.framework; do [ -d "$fw" ] && sign "$fw"; done
for ex in "$SAPP"/PlugIns/*.appex; do [ -d "$ex" ] && sign "$ex"; done
set -o nomatch
sign --entitlements "$ENT" "$SAPP"

# Verify every entitlement key embedded.
EMBEDDED=$(codesign -d --entitlements - "$SAPP" 2>&1 || true)
for k in $(plutil -convert json -o - "$ENT" | python3 -I -c 'import json, sys; print(" ".join(json.load(sys.stdin)))' 2>/dev/null); do
    grep -q "$k" <<< "$EMBEDDED" || { echo "==> $k did not embed; refusing to package" >&2; exit 1; }
done

(cd "$STAGE" && zip -qry "$STAGE/package.tmp" Payload)
mv -f "$STAGE/package.tmp" "$OUT"
echo "==> $OUT ($(du -h "$OUT" | cut -f1))"
echo "Install with: Xcode > Window > Devices and Simulators, or 'ideviceinstaller -i $OUT'"
