# Building the Henge-Xcode IPA (TL-only)

No macOS disk image, no AVPBooter ROM, no Xcode download. Just build from source on a Mac with Xcode.

## Prerequisites (on the Mac)

```bash
# Xcode (from the App Store) — provides clang, xcodebuild, the iOS SDK, codesign
# xcodegen — generates the Xcode project from ios/project.yml (optional; build_ipa.sh doesn't need it)
brew install xcodegen
```

## Build steps

From the `henge-xcode/` folder:

```bash
# Option A: make (macOS test tool)
make              # build/henge-xcode

# Option B: package-ipa (iOS app)
make package-ipa  # ~/Desktop/Henge-Xcode.ipa
```

Equivalently, run `ios/scripts/build_ipa.sh` directly.

## Signing

The build script signs ad hoc with `Henge/Henge.dist.entitlements` (distribution entitlements — no `get-task-allow`, no `dynamic-codesigning`):

- `com.apple.developer.kernel.increased-memory-limit` — larger guest RAM
- `com.apple.developer.kernel.extended-virtual-addressing` — larger address space

For real-device launch, sign with your Apple Developer certificate:

```bash
codesign --force --sign "iPhone Developer: Your Name (TEAMID)" \
  --entitlements Henge/Henge.dist.entitlements \
  Payload/Henge-Xcode.app/Henge-Xcode
```

Override entitlements:
```bash
HENGE_ENTITLEMENTS=Henge/Henge.entitlements make package-ipa
```

## Installing

- **Xcode:** Window › Devices and Simulators › your device › `+` › choose the `.ipa`
- **Command line:** `ideviceinstaller -i ~/Desktop/Henge-Xcode.ipa`
- **SideStore / AltStore:** add the IPA as a local app

## What you need on the device

1. Install the IPA and open Henge-Xcode
2. JIT prewarms a 768 MB executable region at launch. If unavailable, you need StikDebug, StikJIT helper, TrollStore, or jailbreak
3. Copy your Xcode project (`.xcodeproj`) into the app's Documents folder via Files
4. Select your project → Build

## What's NOT in the IPA

- Apple's boot ROM, macOS disk image, Xcode itself — none needed for TL-only
- StikJIT.framework — optional for iOS 27 TXM JIT
