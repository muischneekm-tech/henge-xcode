# Design: Henge-Xcode (TL-only)

## Goal

Run Xcode build tools (`clang`, `swiftc`, `xcodebuild`, `codesign`) directly on iOS through Henge's Mach-O translation layer and arm64→arm64 JIT — without emulating a whole macOS VM.

## Three layers

### 1. JIT engine — `core/` (unchanged from Henge)

Arm64 guest → arm64 host dynamic translator with its own software MMU, TLB, block chaining and exceptions. Guest and host both use 16 KB pages so guest RAM maps onto host pages directly.

### 2. Mach-O translation layer — `tl/loader`

Loads macOS Mach-O executables (clang, swiftc, xcodebuild, codesign) directly, fixes up imports, and binds symbols to iOS shims. No dyld — the loader handles binding itself.

### 3. Minimal macOS personality — `macos_shim/` + `tl/shim/xcode/`

Provides only what build tools actually need:
- **libSystem surface**: read, write, open, close, getpid, gettimeofday, clock_gettime, etc.
- **dyld stubs**: install-name mapping to iOS frameworks or shims
- **Foundation subset**: NSString, NSURL, NSFileManager, NSProcessInfo
- **Code signing**: ad-hoc stub (`codesign_stub_sign`)
- **xcodebuild**: translates invocations toward host clang/swiftc (`xcodebuild_shim`)
- **Process spawn**: `xcode_spawn` runs commands in-process (fork/exec on iOS)

## What's removed from Henge

- Full macOS VM: no AVPBooter ROM, no disk image, no kernel boot
- `host/vm.c`, `host/xcode.c` (VM entry): replaced by `host/xcode-tl.c` (TL entry)
- `devices/`: GPU, USB, audio, networking removed; only minimal config/serial/timer remain
- `ios/Henge/BootROM.swift`, `VirtualMac.swift`, `Machines.swift`, `HomeView.swift`, `SessionView.swift`: replaced by project picker + build view
- Restore/install stack: removed (no macOS installation)

## How to build an app

1. Install the IPA on your iOS device
2. Copy your Xcode project (`.xcodeproj`) into the app's Documents folder
3. Open Henge-Xcode → select your project → Build
4. `clang`/`swiftc` run through the JIT; products appear in the project's `build/` folder

## Status

Skeleton. The JIT core and TL loader compile from Henge sources. The macOS personality shims compile as deliberate stubs. Run a build and the log output reveals which shims to implement next.
