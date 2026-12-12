<h1 align="center">Henge-Xcode</h1>

<p align="center">A minimal fork of <a href="https://github.com/Leviidev/Henge">Henge</a>: only the parts of macOS needed to run Xcode and build apps.</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/Leviidev/Henge?style=for-the-badge&color=2E6BFF&labelColor=111111" alt="GPL-2.0-or-later"></a>
</p>

## What this is

Henge-Xcode is a stripped-down fork of [Henge](https://github.com/Leviidev/Henge) — the arm64-to-arm64 JIT that runs macOS on devices without a hypervisor.

Where Henge boots a full macOS virtual machine (kernel, GPU, every device, ~43 GB of storage), Henge-Xcode keeps **only** what Xcode needs to launch and build an app:

- the **JIT engine** (`core/`) — arm64 guest code translated to arm64 host code, with its own software MMU (unchanged from Henge);
- a **minimal macOS personality** (`macos_shim/`) — the libSystem/syscall surface, dyld, code-signing and xcodebuild shims that Xcode actually calls;
- a **Mach-O loader** (`tl/loader`) that loads Xcode's binaries and binds their imports to host shims;
- just enough **devices** (`devices/`) — serial console, timer, disk, platform config, interrupts, PCIe/virtio block — to boot and read a disk image;
- a small **host tool** (`host/xcode.c`) on macOS that ties it together and runs `xcodebuild`.

Everything else Henge has (the iOS app, the full AppKit translation layer, the GPU/Metal replay, the restore/install stack, networking, audio, USB, tests) is **removed**. If Xcode doesn't touch it, it isn't here.

## Requirements

- A Mac with Xcode installed (Xcode itself is Apple's and is not part of this project).
- macOS arm64 host. The JIT translates arm64 guest code to arm64 host code.
- A macOS disk image / userspace to run inside the emulation (Apple's; not included).

This is a fork skeleton. The macOS personality shims are intentionally minimal stubs: they make the project compile and document exactly which macOS APIs Xcode needs, but bringing Xcode up fully means filling in those shims against a real macOS userspace image. See `docs/DESIGN.md`.

## Build

On the Mac:

```bash
make
make run          # build and start the emulator with a disk image
```

`make` produces `build/henge-xcode`. `make test` runs a tiny JIT smoke test.

## Licence

GPL-2.0-or-later. Henge compiles in no third-party code in this fork (the restore stack, mbedtls, usbmuxd and the AppKit shim were removed), so this fork is a smaller combined work than Henge itself. macOS and Xcode are Apple's and aren't part of this project.

## Compared to Henge

| | Henge | Henge-Xcode |
|---|---|---|
| Goal | Run full macOS on iOS | Run Xcode, build apps |
| JIT (core/) | ✅ kept | ✅ kept, unchanged |
| Full device model | GPU, USB, audio, network, … | serial, timer, disk, PCIe/virtio block only |
| iOS app | ✅ | ❌ removed |
| AppKit translation layer (tl/shim/appkit) | ✅ full | ❌ removed, replaced by a small Xcode shim |
| macOS install/restore stack | ✅ | ❌ removed |
| Code signing | real | ad-hoc stub |
| Storage | ~43 GB | just your app project |
