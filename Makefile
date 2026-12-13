# Henge-Xcode: TL-only build. Loads macOS build tools through the Mach-O
# translation layer and runs them through the JIT. No VM, no ROM, no disk.

CC = clang
CFLAGS = -std=c11 -Wall -Wextra -O2 -g -Icore -Ihost -Idevices
B = build

# JIT engine (core/, verbatim from Henge).
CORE = $(B)/classify.o $(B)/operands.o $(B)/translate.o $(B)/dispatch.o $(B)/mmu.o $(B)/memop.o \
       $(B)/exception.o $(B)/sysreg.o $(B)/machine.o
# Host: JIT region + TL entry point.
HOST = $(B)/jit_region.o $(B)/xcode-tl.o
# Mach-O loader (tl/loader).
TL = $(B)/tl/loader/tl_loader.o $(B)/tl/loader/tl_bundle.o $(B)/tl/loader/tl_stubs.o $(B)/tl/loader/tl_tlv.o
# Shims.
SHIM = $(B)/macos_shim/personality.o $(B)/macos_shim/codesign_stub.o \
       $(B)/macos_shim/xcodebuild_shim.o $(B)/tl/shim/xcode/xcode_shim.o

all: $(B)/henge-xcode

$(B)/henge-xcode: host/xcode-tl.c $(CORE) $(HOST) $(TL) $(SHIM) | $(B)
	$(CC) $(CFLAGS) host/xcode-tl.c $(CORE) $(HOST) $(TL) $(SHIM) \
	    -framework Foundation -framework CoreFoundation -o $@

$(B)/mmu.o: core/mmu.c core/*.h | $(B)
	$(CC) $(CFLAGS) -mgeneral-regs-only -c $< -o $@
$(B)/%.o: core/%.c core/*.h | $(B)
	$(CC) $(CFLAGS) -c $< -o $@
$(B)/%.o: host/%.c host/*.h core/*.h devices/*.h | $(B)
	$(CC) $(CFLAGS) -c $< -o $@
$(B)/%.o: host/%.S | $(B)
	$(CC) -c $< -o $@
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

clean:
	rm -rf $(B)

.PHONY: all clean
