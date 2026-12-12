#!/bin/zsh
# Builds Henge-Xcode.ipa from source code only — no xcodegen, no Homebrew,
# no extra downloads. Just Xcode's built-in tools (xcrun clang, swiftc,
# codesign, zip). Run on any macOS runner with Xcode installed.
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
MACO="$APP/Contents/MacOS"
RESOURCES="$APP/Contents/Resources"

rm -rf "$BUILD"
mkdir -p "$MACO" "$RESOURCES"

echo "[build_ipa] compiling C engine sources..."
C_SRCS=(
  "$ROOT/core/classify.c" "$ROOT/core/operands.c" "$ROOT/core/translate.c"
  "$ROOT/core/dispatch.c" "$ROOT/core/mmu.c" "$ROOT/core/memop.c"
  "$ROOT/core/exception.c" "$ROOT/core/sysreg.c" "$ROOT/core/machine.c"
  "$ROOT/host/jit_region.c" "$ROOT/host/disk.c" "$ROOT/host/vm.c"
  "$ROOT/host/enter.S"
  "$ROOT/devices/cfg.c" "$ROOT/devices/serial.c" "$ROOT/devices/timer.c"
  "$ROOT/devices/platform.c" "$ROOT/devices/gicv3.c" "$ROOT/devices/pcie.c"
  "$ROOT/devices/virtio.c" "$ROOT/devices/virtio_blk.c" "$ROOT/devices/vmapple.c"
  "$ROOT/devices/pvg_lite.c" "$ROOT/devices/pvg_hash.c" "$ROOT/devices/aes.c"
  "$ROOT/devices/bdif.c" "$ROOT/devices/pl011.c" "$ROOT/devices/pl031.c"
  "$ROOT/devices/pl061.c" "$ROOT/devices/virtio_balloon.c"
  "$ROOT/devices/virtio_input.c" "$ROOT/devices/virtio_net.c"
  "$ROOT/devices/virtio_snd.c" "$ROOT/devices/virtio_usb.c"
  "$ROOT/devices/xhci.c" "$ROOT/devices/metallib.c"
  "$IOS/Henge/Native/henge-vm.c" "$IOS/Henge/Native/henge-ios-jit.c"
)
C_OBJS=()
for src in "${C_SRCS[@]}"; do
  base="$(basename "${src%.*}")"
  case "$src" in
    *.S)  xcrun --sdk iphoneos clang -arch arm64 -miphoneos-version-min=17.0 -isysroot "$SDK" -c "$src" -o "$BUILD/$base.o" ;;
    *.m)  xcrun --sdk iphoneos clang -arch arm64 -miphoneos-version-min=17.0 -isysroot "$SDK" -fobjc-arc -c "$src" -o "$BUILD/$base.o" ;;
    *)    xcrun --sdk iphoneos clang -arch arm64 -miphoneos-version-min=17.0 -isysroot "$SDK" \
             -std=c11 -Wall -Wextra -O2 -g \
             -I"$ROOT/core" -I"$ROOT/host" -I"$ROOT/devices" \
             -c "$src" -o "$BUILD/$base.o" ;;
  esac
  C_OBJS+=("$BUILD/$base.o")
done

echo "[build_ipa] compiling Swift module (all files together)..."
SWIFT_SRCS=(
  "$IOS/Henge/HengeApp.swift"
  "$IOS/Henge/HengeAppDelegate.swift"
  "$IOS/Henge/HomeView.swift"
  "$IOS/Henge/BuildView.swift"
  "$IOS/Henge/SettingsView.swift"
  "$IOS/Henge/SessionView.swift"
  "$IOS/Henge/Machines.swift"
  "$IOS/Henge/VirtualMac.swift"
  "$IOS/Henge/JITBootstrap.swift"
  "$IOS/Henge/JITCoordinator.swift"
  "$IOS/Henge/HengeLog.swift"
  "$IOS/Henge/Entitlements.swift"
  "$IOS/Henge/EngineTuning.swift"
  "$IOS/Henge/BootROM.swift"
  "$IOS/Henge/JITSetupFlow.swift"
)
SWIFT_OBJS=()
for src in "${SWIFT_SRCS[@]}"; do
  base="$(basename "${src%.*}")"
  xcrun --sdk iphoneos swiftc -target arm64-apple-ios17.0 -sdk "$SDK" \
    -emit-object -c "$src" -o "$BUILD/$base.o" \
    -import-objc-header "$IOS/Henge/HengeBridge.h" \
    -I"$ROOT/core" -I"$ROOT/host" -I"$ROOT/devices"
  SWIFT_OBJS+=("$BUILD/$base.o")
done

echo "[build_ipa] linking executable (swiftc links Swift runtime automatically)..."
xcrun --sdk iphoneos swiftc -target arm64-apple-ios17.0 -sdk "$SDK" \
  -o "$MACO/Henge-Xcode" \
  "${C_OBJS[@]}" "${SWIFT_OBJS[@]}" \
  -framework Foundation -framework CoreFoundation -framework UIKit -framework SwiftUI \
  -framework Metal -framework IOSurface -framework QuartzCore -framework CoreGraphics \
  -framework CoreText -lz -lcompression

echo "[build_ipa] copying Info.plist and entitlements..."
cp "$IOS/Henge/Info.plist" "$RESOURCES/Info.plist"
cp "$ROOT/Henge.entitlements" "$RESOURCES/Entitlements.plist"

echo "[build_ipa] codesigning..."
codesign --force --sign - --timestamp=none \
  --entitlements "$ROOT/Henge.entitlements" "$MACO/Henge-Xcode"

echo "[build_ipa] packaging IPA..."
STAGE="$(mktemp -d "$BUILD/stage.XXXXXX")"
mkdir -p "$STAGE/Payload"
cp -R "$APP" "$STAGE/Payload/"
(cd "$STAGE" && zip -qry "$STAGE/package.tmp" Payload)
mv -f "$STAGE/package.tmp" "$OUT"
rm -rf "$STAGE"

echo "==> $OUT ($(du -h "$OUT" | cut -f1))"
echo "Install with: Xcode > Window > Devices and Simulators > your device > +"
