<h1 align="center">Henge-Xcode</h1>

<p align="center">Build apps with Xcode on iOS — drop source code, no VM, no ROM, no disk image.</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/Leviidev/Henge?style=for-the-badge&color=2E6BFF&labelColor=111111" alt="GPL-2.0-or-later"></a>
</p>

## What this is

Henge-Xcode is a fork of [Henge](https://github.com/Leviidev/Henge) that strips out the full macOS VM and keeps only what's needed to compile source code on iOS.

Instead of booting a whole macOS virtual machine (which needs a boot ROM, a 43 GB disk image, and Apple's AVPBooter), Henge-Xcode loads macOS build tools (`clang`, `swiftc`, `xcodebuild`, `codesign`) **directly** through Henge's Mach-O translation layer and runs them through the arm64→arm64 JIT on iOS.

**No .xcodeproj needed** — drop raw source files (`.c`, `.cpp`, `.m`, `.mm`, `.swift`) into the app's Documents folder and build them directly.

- **No macOS download** — no `.dmg`, no `.ipsw`, no 43 GB disk image
- **No AVPBooter ROM** — no Apple boot ROM to fetch
- **No Xcode download** — `clang`/`swiftc` run through the JIT, bound to iOS shims
- **No .xcodeproj** — just source files
- **JIT included** — arm64→arm64 dynamic translator (unchanged from Henge core)
- **TL-only** — Mach-O loader loads macOS executables directly; imports bind to iOS shims

## Requirements

- iOS 17 or later, arm64 device (A14/M1 or newer)
- JIT: StikDebug, TrollStore, jailbreak, or built-in StikJIT helper (iOS 26+)
- Source files copied into the app's Documents folder (via Files app)

This is a fork skeleton. The macOS personality shims are deliberate stubs — each logs when called, so running a build reveals which macOS APIs the tools need.

## Build (Mac with Xcode)

```bash
cd henge-xcode
make              # build/henge-xcode (macOS test tool)
make package-ipa  # ~/Desktop/Henge-Xcode.ipa (iOS app)
```

Or via GitHub Actions: Actions → Build Henge-Xcode IPA → Run workflow.

## How to use

1. Install the IPA on your iOS device
2. Open Henge-Xcode — JIT prewarms a 768 MB executable region at launch
3. Tap **Import** to pick source files (`.c`, `.cpp`, `.m`, `.mm`, `.swift`) from anywhere on your device — no Files app needed
4. Select a source file/folder → Build
5. Products appear through the JIT-emulated toolchain

## Licence

GPL-2.0-or-later. macOS and Xcode are Apple's and aren't part of this project.

## Compared to Henge

| | Henge | Henge-Xcode |
|---|---|---|
| Goal | Run full macOS on iOS | Compile source on iOS via Xcode tools |
| JIT (core/) | ✅ kept | ✅ kept, unchanged |
| VM / ROM / disk | full macOS VM | ❌ removed |
| Input | macOS disk image | source files (.c/.cpp/.m/.swift) |
| Download size | ~43 GB macOS image | just your source files |
