#ifndef HENGE_XCODE_VM_H
#define HENGE_XCODE_VM_H

#include <stddef.h>
#include <stdint.h>

/* The engine (host/vm.h) as the Swift side sees it, stripped to what
   Xcode's build pipeline needs: boot an installed macOS and run xcodebuild. */

/* Builds the machine from the ROM + disk on the JIT region the app holds.
   0, or -1 with a reason in err. */
int henge_vm_boot(const char *rom, const char *disk, const char *aux, uint64_t ecid,
                  uint64_t seed, uint64_t ram_mb, int cpus, char *err, size_t errlen);
/* Stop at the next block; the CPU threads end. */
void henge_vm_stop(void);
/* 0 not started, 1 running, 2 stopped. */
int henge_vm_state(void);
/* Human-readable terminal reason once state is 2. */
const char *henge_vm_exit_reason(void);
/* Set the guest's reported identity (chip, product name, model id). */
void henge_vm_set_identity(const char *soc_name, const char *product_name, const char *model_id);
/* Input: Linux key codes. */
void henge_vm_key(uint16_t code, int down);

#endif
