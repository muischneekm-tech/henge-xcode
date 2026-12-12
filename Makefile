# Henge-Xcode: a minimal fork of Henge that only emulates the parts of macOS
# needed to run Xcode and build apps. Builds on a Mac with clang/Xcode.
#
# Kept from Henge: core/ (the arm64->arm64 JIT, unchanged), a trimmed host/ and
# devices/, tl/loader (Mach-O loader) and a new macos_shim/ + tl/shim/xcode/.
# Removed: the iOS app, the AppKit translation layer, the restore/install stack,
# networking, audio, USB, the full GPU replay and the tests.

CC = clang
CFLAGS = -std=c11 -Wall -Wextra -O2 -g -Icore -Ihost -Idevices
B = build

# The JIT engine (untouched Henge core).
CORE = $(B)/classify.o $(B)/operands.o $(B)/translate.o $(B)/dispatch.o $(B)/mmu.o $(B)/memop.o \
       $(B)/exception.o $(B)/sysreg.o $(B)/machine.o
# Host: VM lifecycle, JIT region, disk, CPU entry.
HOST = $(B)/jit_region.o $(B)/enter.o $(B)/disk.o $(B)/vm.o $(B)/xcode.o
# Devices: only what a build needs.
DEV = $(B)/serial.o $(B)/timer.o $(B)/platform.o $(B)/cfg.o $(B)/gicv3.o $(B)/pcie.o \
      $(B)/virtio.o $(B)/virtio_blk.o $(B)/vmapple.o $(B)/pvg_lite.o $(B)/pvg_hash.o
# Mach-O loader (Henge tl/loader).
TL = $(B)/tl/loader/tl_loader.o $(B)/tl/loader/tl_bundle.o $(B)/tl/loader/tl_stubs.o $(B)/tl/loader/tl_tlv.o
# The tiny Xcode shim layer.
TL_SHIM = $(B)/tl/shim/xcode/xcode_shim.o
# The minimal macOS personality.
SHIM = $(B)/macos_shim/personality.o $(B)/macos_shim/codesign_stub.o $(B)/macos_shim/xcodebuild_shim.o

all: $(B)/henge-xcode

$(B)/henge-xcode: host/xcode.c $(CORE) $(HOST) $(DEV) $(TL) $(TL_SHIM) $(SHIM) | $(B)
	$(CC) $(CFLAGS) host/xcode.c $(CORE) $(HOST) $(DEV) $(TL) $(TL_SHIM) $(SHIM) \
	    -framework Foundation -framework CoreFoundation -o $@

# mmu.c runs with the guest's SIMD registers live.
$(B)/mmu.o: core/mmu.c core/*.h host/*.h | $(B)
	$(CC) $(CFLAGS) -mgeneral-regs-only -c $< -o $@
$(B)/%.o: core/%.c core/*.h | $(B)
	$(CC) $(CFLAGS) -c $< -o $@
$(B)/%.o: host/%.c host/*.h core/*.h devices/*.h | $(B)
	$(CC) $(CFLAGS) -c $< -o $@
$(B)/%.o: host/%.S | $(B)
	$(CC) -c $< -o $@
$(B)/%.o: devices/%.c devices/*.h core/*.h host/*.h | $(B)
	$(CC) $(CFLAGS) -c $< -o $@
$(B)/tl/loader/%.o: tl/loader/%.c tl/loader/*.h | $(B)
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -c $< -o $@
$(B)/tl/loader/%.o: tl/loader/%.m tl/loader/*.h | $(B)
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -fobjc-arc -Wno-unused-parameter -c $< -o $@
$(B)/tl/loader/%.o: tl/loader/%.S | $(B)
	@mkdir -p $(dir $@)
	$(CC) -c $< -o $@
$(B)/tl/shim/xcode/%.o: tl/shim/xcode/%.m tl/shim/xcode/*.h | $(B)
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -fobjc-arc -c $< -o $@
$(B)/macos_shim/%.o: macos_shim/%.c macos_shim/*.h | $(B)
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -c $< -o $@
$(B)/macos_shim/%.o: macos_shim/%.m macos_shim/*.h | $(B)
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -fobjc-arc -c $< -o $@

$(B):
	mkdir -p $(B)

# Smoke test: translate and run a tiny guest program through the JIT.
test: $(B)/test_xcode_jit
	$(B)/test_xcode_jit

$(B)/test_xcode_jit: tests/test_xcode_jit.c $(CORE) $(B)/jit_region.o | $(B)
	$(CC) $(CFLAGS) -Itests $^ -o $@

# Informational: needs a macOS disk image (Apple's; not included).
run: $(B)/henge-xcode
	@echo "usage: ./build/henge-xcode --disk <macos image> --rom <AVPBooter bin> --project <app folder>"
	@echo "No disk image or ROM is included in this fork (macOS is Apple's)."

# ---- iOS: build the engine as a static library for the Henge-Xcode app ----
# make ios-lib -> build/ios/libhengevm.a (linked by ios/project.yml).
IOS_SDK = $(shell xcrun --sdk iphoneos --show-sdk-path 2>/dev/null)
IOS_CC = xcrun --sdk iphoneos clang -arch arm64 -miphoneos-version-min=17.0 -isysroot $(IOS_SDK)
IB = build/ios
# Everything except the removed subsystems (no net, audio, usb, snapshot, install).
IOS_SRC = $(wildcard core/*.c) host/jit_region.c host/disk.c host/vm.c host/enter.S \
          $(filter-out devices/pvg_mac.m,$(wildcard devices/*.c))
IOS_OBJ = $(patsubst %.c,$(IB)/%.o,$(filter %.c,$(IOS_SRC))) \
          $(patsubst %.S,$(IB)/%.o,$(filter %.S,$(IOS_SRC)))

ios-lib: $(IB)/libhengevm.a

$(IB):
	mkdir -p $(IB)

$(IB)/core/mmu.o: core/mmu.c core/*.h | $(IB)
	@mkdir -p $(dir $@)
	$(IOS_CC) $(CFLAGS) -mgeneral-regs-only -c $< -o $@
$(IB)/%.o: %.c core/*.h host/*.h devices/*.h | $(IB)
	@mkdir -p $(dir $@)
	$(IOS_CC) $(CFLAGS) -c $< -o $@
$(IB)/%.o: %.S | $(IB)
	@mkdir -p $(dir $@)
	$(IOS_CC) -c $< -o $@
$(IB)/libhengevm.a: $(IOS_OBJ)
	rm -f $@
	xcrun --sdk iphoneos libtool -static -o $@ $(IOS_OBJ)

# ---- Package the IPA (macOS + Xcode required) ----
#   make package-ipa          -> ~/Desktop/Henge-Xcode.ipa
#   make package-ipa IPAGEN=1 --trollstore style via HENGE_IPA_OUT
package-ipa: ios-lib
	@if ! command -v xcodegen >/dev/null 2>&1; then \
		echo "xcodegen required: brew install xcodegen" >&2; exit 1; \
	fi
	cd ios && zsh scripts/package_ipa.sh

clean:
	rm -rf $(B) ios/build

.PHONY: all test run ios-lib package-ipa clean
