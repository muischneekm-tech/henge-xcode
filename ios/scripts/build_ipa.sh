#!/bin/zsh
# Builds Henge-Xcode.ipa from source code only — TL-only approach.
# No xcodegen, no Homebrew, no VM, no ROM, no disk image.
# Just Xcode's built-in tools (xcrun clang, swiftc, codesign, zip).
#
#   ios/scripts/build_ipa.sh   -> ~/Desktop/Henge-Xcode.ipa
#
set -euo pipefail

IOS="$(cd "$(dirname "$0")/.." && pwd)"
ROOT="$(cd "$IOS/.." && pwd)"
OUT="${HENGE_IPA_OUT:-$HOME/Desktop/Henge-Xcode.ipa}"
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"

BUILD="$IOS/build"
APP="$BUILD/Henge-Xcode.app"

rm -rf "$BUILD"
mkdir -p "$APP"

echo "[build_ipa] compiling C engine + loader sources..."
C_SRCS=(
  "$ROOT/core/classify.c" "$ROOT/core/operands.c" "$ROOT/core/translate.c"
  "$ROOT/core/dispatch.c" "$ROOT/core/mmu.c" "$ROOT/core/memop.c"
  "$ROOT/core/exception.c" "$ROOT/core/sysreg.c" "$ROOT/core/machine.c"
  "$ROOT/host/jit_region.c" "$ROOT/host/xcode-tl.c"
  "$ROOT/devices/cfg.c" "$ROOT/devices/serial.c" "$ROOT/devices/timer.c"
  "$ROOT/devices/platform.c" "$ROOT/devices/gicv3.c" "$ROOT/devices/pcie.c"
  "$ROOT/devices/virtio.c" "$ROOT/devices/virtio_blk.c" "$ROOT/devices/vmapple.c"
  "$ROOT/devices/aes.c"
  "$IOS/Henge/Native/henge-ios-jit.c"
  "$ROOT/tl/loader/tl_loader.c" "$ROOT/tl/loader/tl_bundle.m" "$ROOT/tl/loader/tl_stubs.m" "$ROOT/tl/loader/tl_tlv.S"
  "$ROOT/tl/shim/xcode/xcode_shim.m"
  "$ROOT/macos_shim/personality.c" "$ROOT/macos_shim/codesign_stub.c" "$ROOT/macos_shim/xcodebuild_shim.m"
)
C_OBJS=()
for src in "${C_SRCS[@]}"; do
  base="$(basename "${src%.*}")"
  case "$src" in
    *.S)  xcrun --sdk iphoneos clang -arch arm64 -miphoneos-version-min=17.0 -isysroot "$SDK" -c "$src" -o "$BUILD/$base.o" ;;
    *.m)  xcrun --sdk iphoneos clang -arch arm64 -miphoneos-version-min=17.0 -isysroot "$SDK" -fobjc-arc \
             -I"$ROOT/core" -I"$ROOT/host" -I"$ROOT/devices" -I"$ROOT/tl/loader" -c "$src" -o "$BUILD/$base.o" ;;
    *)    xcrun --sdk iphoneos clang -arch arm64 -miphoneos-version-min=17.0 -isysroot "$SDK" \
             -std=c11 -Wall -Wextra -O2 -g \
             -I"$ROOT/core" -I"$ROOT/host" -I"$ROOT/devices" -I"$ROOT/tl/loader" -I"$ROOT/macos_shim" \
             -c "$src" -o "$BUILD/$base.o" ;;
  esac
  C_OBJS+=("$BUILD/$base.o")
done

echo "[build_ipa] compiling Swift + linking executable in one pass..."
SWIFT_SRCS=(
  "$IOS/Henge/HengeApp.swift"
  "$IOS/Henge/HengeAppDelegate.swift"
  "$IOS/Henge/BuildView.swift"
  "$IOS/Henge/SettingsView.swift"
  "$IOS/Henge/Project.swift"
  "$IOS/Henge/Projects.swift"
  "$IOS/Henge/JITBootstrap.swift"
  "$IOS/Henge/JITCoordinator.swift"
  "$IOS/Henge/HengeLog.swift"
  "$IOS/Henge/Entitlements.swift"
  "$IOS/Henge/EngineTuning.swift"
)
xcrun --sdk iphoneos swiftc -target arm64-apple-ios17.0 -sdk "$SDK" \
  -o "$APP/Henge-Xcode" \
  "${C_OBJS[@]}" "${SWIFT_SRCS[@]}" \
  -import-objc-header "$IOS/Henge/HengeBridge.h" \
  -I"$ROOT/core" -I"$ROOT/host" -I"$ROOT/devices" -I"$ROOT/tl/loader" -I"$ROOT/macos_shim" \
  -framework Foundation -framework CoreFoundation -framework UIKit -framework SwiftUI \
  -framework Metal -framework IOSurface -framework QuartzCore -framework CoreGraphics \
  -framework CoreText -lz -lcompression -lobjc

echo "[build_ipa] copying Info.plist and entitlements..."
ENT="${HENGE_ENTITLEMENTS:-$ROOT/Henge/Henge.dist.entitlements}"
cp "$IOS/Henge/Info.plist" "$APP/Info.plist"
cp "$ENT" "$APP/Entitlements.plist"

echo "[build_ipa] codesigning with $ENT..."
codesign --force --sign - --timestamp=none \
  --entitlements "$ENT" "$APP/Henge-Xcode"

echo "[build_ipa] packaging IPA..."
STAGE="$(mktemp -d "$BUILD/stage.XXXXXX")"
mkdir -p "$STAGE/Payload"
cp -R "$APP" "$STAGE/Payload/"
(cd "$STAGE" && zip -qry "$STAGE/package.tmp" Payload)
mv -f "$STAGE/package.tmp" "$OUT"
rm -rf "$STAGE"

echo "==> $OUT ($(du -h "$OUT" | cut -f1))"
echo "Install with: Xcode > Window > Devices and Simulators > your device > +"
echo "No macOS disk image, no AVPBooter ROM, no Xcode download needed."
