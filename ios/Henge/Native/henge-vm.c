/* Henge-Xcode: the engine (host/vm.h) as the Swift side sees it.
   Stripped to boot + stop + state: no networking, audio, snapshot, install or
   translation layer, because Xcode's build pipeline doesn't need them. */

#include "host/vm.h"
#include "host/disk.h"
#include "machine.h"
#include "devices/cfg.h"
#include "devices/vmapple.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <pthread.h>

#define HENGE_EXPORT __attribute__((visibility("default")))

static int state;            /* 0 not started, 1 running, 2 stopped */
static int exit_reason;
static pthread_t cpu_thread;
static int cpu_thread_started = 0;

/* The JIT region the app prewarmed; the engine attaches to it. */
extern void *henge_xcode_jit_rx;
extern void *henge_xcode_jit_rw;
extern size_t henge_xcode_jit_bytes;

static void *cpu0_thread(void *arg) {
    (void)arg;
    exit_reason = hv_vm_run_cpu0();
    return NULL;
}

HENGE_EXPORT int henge_vm_boot(const char *rom, const char *disk, const char *aux,
                               uint64_t ecid, uint64_t seed, uint64_t ram_mb,
                               int cpus, char *err, size_t errlen) {
    HvVmConfig vc = {0};
    vc.rom = rom;
    vc.disk = disk;
    vc.aux = aux;
    vc.aux_offset = 0;
    vc.ecid = ecid;
    vc.seed = seed;
    vc.ram_mb = ram_mb;
    vc.ncpus = cpus > 0 ? cpus : 4;
    vc.log = 1;
    vc.no_net = 1;
    vc.no_sound = 1;
    vc.installer = 0;
    vc.serial = "HENGE-XCODE";
    if (henge_xcode_jit_rx) {
        vc.jit_rx = henge_xcode_jit_rx;
        vc.jit_rw = henge_xcode_jit_rw;
        vc.jit_bytes = henge_xcode_jit_bytes;
    }
    char e[256];
    if (hv_vm_create(&vc, e, sizeof e) != 0) {
        snprintf(err, errlen, "%s", e);
        return -1;
    }
    state = 1;
    /* Run CPU 0 on a background thread; hv_vm_run_cpu0 starts the other CPUs. */
    if (pthread_create(&cpu_thread, NULL, cpu0_thread, NULL) != 0) {
        state = 2;
        snprintf(err, errlen, "could not start CPU thread");
        return -1;
    }
    cpu_thread_started = 1;
    return 0;
}

HENGE_EXPORT void henge_vm_stop(void) {
    if (state != 1) return;
    hv_vm_stop();
    if (cpu_thread_started) pthread_join(cpu_thread, NULL);
    state = 2;
    hv_vm_destroy();
}

HENGE_EXPORT int henge_vm_state(void) { return state; }

HENGE_EXPORT const char *henge_vm_exit_reason(void) {
    return hv_vm_reason_name(exit_reason);
}

HENGE_EXPORT void henge_vm_set_identity(const char *soc_name,
                                        const char *product_name,
                                        const char *model_id) {
    /* Handled by the config region / device-tree fixup in host/xcode.c. */
    (void)soc_name; (void)product_name; (void)model_id;
}

HENGE_EXPORT void henge_vm_key(uint16_t code, int down) {
    hv_vm_key(code, down);
}
