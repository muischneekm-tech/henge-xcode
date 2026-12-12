# Building the Henge-Xcode IPA

The IPA is the iOS app that runs the macOS emulator. It requires **macOS with Xcode** (Xcode 27+) and `xcodegen`. It cannot be built on Windows or Linux.

## Prerequisites (on the Mac)

```bash
# 1. Xcode (from the App Store) — provides clang, xcodebuild, the iOS SDK, codesign
# 2. xcodegen — generates the Xcode project from ios/project.yml
brew install xcodegen

# 3. (Optional, for JIT on iOS 27/TXM) StikJIT from Husk
#    Heng-Xcode's JIT prewarms a 768 MB executable region at launch. On iOS 27
#    (TXM) only an attached debugger can grant executable memory, so you need
#    StikDebug or Henge's built-in StikJIT helper. Clone Husk and set HUSK:
git clone https://github.com/Leviidev/Husk.git ~/Documents/Coding/Husk
export HUSK=~/Documents/Coding/Husk
```

## Build steps

From the `henge-xcode/` folder:

```bash
# 1. Build the engine for iOS arm64 (build/ios/libhengevm.a)
make ios-lib

# 2. Generate + build the Xcode project and package the IPA
make package-ipa

# Output: ~/Desktop/Henge-Xcode.ipa   (or set HENGE_IPA_OUT)
```

Equivalently, run the pieces manually:

```bash
make ios-lib
cd ios
xcodegen generate
xcodebuild -project Henge-Xcode.xcodeproj -scheme "Henge-Xcode" \
    -configuration Release -sdk iphoneos \
    -destination 'generic/platform=iOS' build
zsh scripts/package_ipa.sh
```

## Signing

`scripts/package_ipa.sh` signs the bundle **ad hoc** (`codesign --sign -`) and embeds the entitlements from `Henge/Henge.entitlements`:

- `get-task-allow` — lets StikDebug/StikJIT attach (needed for JIT on iOS 26+)
- `dynamic-codesigning` — lets the app mprotect pages executable (needed without a debugger)
- `com.apple.developer.kernel.increased-memory-limit` — larger guest RAM
- `com.apple.developer.kernel.extended-virtual-addressing` — guest RAM + JIT region past the default cap

A free Apple team can sign with fewer entitlements; override with:

```bash
HENGE_ENTITLEMENTS=Henge/Henge.personal.entitlements make package-ipa
```

## Installing the IPA

- **Xcode:** Window › Devices and Simulators › your device › `+` › choose the `.ipa`
- **Command line:** `ideviceinstaller -i ~/Desktop/Henge-Xcode.ipa` (needs libimobiledevice)
- **SideStore / AltStore:** add the IPA as a local app

## What you need on the device

1. Install the IPA and open Henge-Xcode.
2. Grant JIT (the app prewarms a 768 MB executable region at launch). If JIT reports unavailable, you need StikDebug, the built-in StikJIT helper, TrollStore, or a jailbreak.
3. Drop a macOS disk image (`.dmg`, Apple's) into the app's Documents folder via the Files app.
4. Boot the Mac: on first boot, **BootROM.swift** downloads Apple's AVPBooter from Apple's macOS 14.6.1 restore image via a ~860 KB HTTP byte-range request, decompresses it with `compression_decode_buffer` (LZFSE), verifies its SHA-256 (`fd4973e4…`), and caches it in Application Support as `AVPBooter.vmapple2.bin`. Only ~1 MB is downloaded, never the full 15 GB IPSW.
5. Open the **Build** tab and run `xcodebuild` inside it.

## What's NOT in the IPA

- Apple's boot ROM (AVPBooter) and macOS disk image — fetched/supplied by you; never shipped. The ROM is auto-downloaded from Apple at first boot (see above).
- StikJIT.framework — only needed for TXM JIT on iOS 27; fetched by `fetch_deps.sh` from a Husk checkout.
- The restore/install stack (libirecovery, usbmuxd, …) — removed; this fork boots an already-installed macOS.
