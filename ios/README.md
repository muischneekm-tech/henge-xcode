# ios/ — Henge-Xcode iOS app

Minimal iOS app that runs the macOS emulator so you can use Xcode inside and build apps.

## Build

```bash
cd henge-xcode
make ios-lib          # build/ios/libhengevm.a
make package-ipa      # ~/Desktop/Henge-Xcode.ipa   (macOS + Xcode + xcodegen)
```

See `docs/IPA_BUILD.md` for full steps.

## Layout

- `Henge/` — SwiftUI app + Objective-C bridging header + the C engine bridge
  - `HengeApp.swift`, `HomeView.swift`, `BuildView.swift`, `SettingsView.swift`, …
  - `Native/henge-vm.c/h` — host/vm.h as Swift sees it (boot, stop, state)
  - `Native/henge-ios-jit.c/h` — dual-mapped JIT memory (MAP_JIT route; StikJIT for TXM)
- `HengeJITHelper/` — built-in StikJIT debugger process (iOS 26+, optional)
- `project.yml` — xcodegen project description
- `scripts/package_ipa.sh` — unsigned build + ad-hoc sign + zip to .ipa
- `scripts/fetch_deps.sh` — StikJIT + slirp/glib from a Husk checkout (optional)

## Notes

- The C engine (`core/`, `host/`, `devices/`) is built once by `make ios-lib` into `build/ios/libhengevm.a` and linked by the Xcode project.
- No networking, audio, snapshot or restore code is linked: Xcode's build pipeline doesn't need them.
- The JIT region is prewarmed at app launch (768 MB). On iOS 27 (TXM) this needs an attached debugger; see `JITBootstrap.swift`.
