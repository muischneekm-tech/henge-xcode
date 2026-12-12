# Design: Henge-Xcode

## Goal

Run Xcode well enough to build an app, emulating only the parts of macOS Xcode actually touches. Henge boots an entire macOS VM; this fork boots just enough macOS that Xcode's build pipeline (`xcodebuild` → `clang`/`swiftc` → `libtool`/`codesign`) can run.

## The three layers

### 1. JIT engine — `core/` (unchanged from Henge)

Arm64 guest → arm64 host dynamic translator with its own software MMU, TLB, block chaining and exceptions. Guest and host use 16 KB pages so guest RAM maps onto host pages directly.

This is kept verbatim because it is the part that lets you use JIT without a hypervisor, and it is the hardest part to reimplement.

### 2. Minimal macOS personality — `macos_shim/`

Instead of a full Darwin kernel, the guest userspace makes syscalls that this layer answers by forwarding to the host macOS. It provides only:

- **libSystem surface** — `read`, `write`, `open`, `close`, `mmap`, `munmap`, `fork`, `posix_spawn`, `exec`, `waitpid`, `exit`, `clock_gettime`, `getpid`, `getuid`, `fcntl`, `ioctl`, `stat`, `lstat`, `opendir`/`readdir`/`closedir`, `socket`, `connect`, `select`/`poll`, `errno`. Everything else returns `ENOSYS` with a log line, so the missing set is discoverable by running Xcode.
- **dyld** — a minimal dynamic loader that resolves `@rpath` and install names to host libraries or shims.
- **Foundation subset** — `NSString`, `NSURL`, `NSFileManager`, `NSProcessInfo`, `NSRunLoop` — just enough for Xcode's UI and tool invocations.
- **Code signing** — an ad-hoc signing stub (`codesign_stub.c`) that accepts any bundle and produces a valid-enough Mach-O signature for local builds. Real App Store signing is not supported.
- **xcodebuild** — `xcodebuild_shim.m` translates an `xcodebuild` invocation into a real host `clang`/`swiftc` invocation, writing products into the guest's (host-backed) build folder.

### 3. Mach-O loader + host tool — `tl/loader`, `host/xcode.c`

`tl/loader` loads an arm64 macOS Mach-O executable and its frameworks, fixes up imports, and binds symbols to shims (exactly as Henge's translation layer does). `host/xcode.c` builds the `HvMachine`, maps the disk image, loads the macOS userspace image through the loader, and starts the JIT.

## What was removed from Henge (and why)

- `ios/` — the iPhone/iPad app. Xcode runs on a Mac, not iOS.
- `tl/shim/appkit/` — Henge's full AppKit→UIKit translation layer (hundreds of KB of Objective-C). Not needed to run a build; replaced by a tiny `tl/shim/xcode/`.
- `third_party/` — mbedtls, usbmuxd, libirecovery, idevicerestore, libplist, libimobiledevice. These exist only to install/restore a full macOS image, which this fork does not do.
- `host/net_slirp.c`, `host/dns_proxy.c`, `host/share.c`, `host/audio_mac.c`, `host/usb_host.c` — network, clipboard sharing, audio and USB. Xcode builds offline against a local project folder.
- `devices/xhci.c`, `devices/xhci.h`, `devices/pvg_metal.m`, `devices/metallib.c` — the trackpad/USB input and Metal GPU replay. A headless build needs a framebuffer at most; `pvg_lite`/`pvg_hash` remain as the command parser.
- `tests/` — Henge's instruction-level tests, replaced by one smoke test.

## How to build an app with it

1. Obtain a macOS arm64 userspace/kernel image (Apple's; not included) and place it at `build/macos.disk`.
2. `make` → `build/henge-xcode`.
3. `./build/henge-xcode --disk build/macos.disk --project ~/MyApp --scheme MyApp`
   - The JIT boots the macOS userspace.
   - `xcodebuild` runs inside, its `clang`/`swiftc`/`codesign` calls are shimmed to host tools.
   - Products appear in the project's `build/` folder on the host.

## Status

Skeleton. The JIT core and device model compile from Henge sources. The macOS personality shims compile as deliberate stubs (each logs when called and returns an appropriate stub result). The next step is to run Xcode inside and fill in whichever shim it actually needs — the log output from the stubs is that list.
