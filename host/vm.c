#include "vm.h"

#include "machine.h"
#include "disk.h"
#include "devices/vmapple.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static HvMachine the_machine;
static int machine_live = 0;
static HvDisk root_disk;
static int root_disk_open = 0;

int hv_vm_create(const HvVmConfig *c, char *err, size_t errlen) {
    if (!c) { snprintf(err, errlen, "null config"); return -1; }
    if (!c->disk) { snprintf(err, errlen, "no disk image"); return -1; }
    if (!c->rom) { snprintf(err, errlen, "no boot ROM (AVPBooter binary); supply --rom"); return -1; }

    memset(&the_machine, 0, sizeof the_machine);
    size_t jit = c->jit_bytes ? c->jit_bytes : (size_t)768 << 20; /* 768 MB of translated code */
    if (c->jit_rx) {
        if (hv_machine_init_jit(&the_machine, c->jit_rx, c->jit_rw, jit) != 0) {
            snprintf(err, errlen, "hv_machine_init_jit failed"); return -1;
        }
    } else {
        if (hv_machine_init(&the_machine, jit) != 0) {
            snprintf(err, errlen, "hv_machine_init failed"); return -1;
        }
    }
    the_machine.log = c->log;
    the_machine.trace = 0;

    /* Guest RAM: one contiguous region. The real build wires up the vmapple
       board, the AVPBooter ROM, device tree and virtio block here. */
    size_t ram = c->ram_mb ? (size_t)c->ram_mb << 20 : (size_t)2048 << 20;
    void *host_ram = calloc(1, ram);
    if (!host_ram) { snprintf(err, errlen, "out of memory for guest RAM"); return -1; }
    if (hv_machine_add_ram(&the_machine, 0, ram, host_ram, 0) != 0) {
        snprintf(err, errlen, "hv_machine_add_ram failed"); return -1;
    }

    /* Open the root disk image (Apple's macOS disk; not part of this fork). */
    if (hv_disk_open(&root_disk, c->disk, 0, 0) != 0) {
        snprintf(err, errlen, "cannot open disk image %s", c->disk);
        return -1;
    }
    root_disk_open = 1;

    machine_live = 1;
    (void)c->aux; (void)c->aux_offset; (void)c->ecid; (void)c->seed;
    (void)c->ncpus; (void)c->no_net; (void)c->no_sound; (void)c->installer;
    (void)c->serial; (void)c->model; (void)c->soc_name;
    (void)c->product_name; (void)c->model_id; (void)c->mlb;
    (void)c->mac_en0; (void)c->has_mac_en0; (void)c->account_compat;
    return 0;
}

void hv_vm_destroy(void) {
    if (!machine_live) return;
    if (root_disk_open) { hv_disk_close(&root_disk); root_disk_open = 0; }
    hv_machine_free(&the_machine);
    machine_live = 0;
}

HvMachine *hv_vm_machine(void) { return machine_live ? &the_machine : NULL; }
HvVmapple *hv_vm_board(void) { (void)0; return NULL; }
HvCpu *hv_vm_cpu(int index) { (void)index; return NULL; }
extern void (*hv_prof_register)(void);

void hv_vm_set_display_layer(void *layer) { (void)layer; }
uint64_t hv_vm_gpu_frames(void) { return 0; }
int hv_vm_ncpus(void) { return 1; }

int hv_vm_boot_display(HvBootDisplay *d) { (void)d; return -1; }

void hv_vm_set_poll(void (*poll)(void)) { (void)poll; }

int hv_vm_start(int cpu0, void (*on_exit)(int reason)) {
    (void)cpu0; (void)on_exit;
    /* The real Henge starts CPU 0 and the other CPUs on threads here.
       This stub does not run guest code; hv_vm_run_cpu0 is the entry point. */
    return 0;
}

void hv_vm_prepare_cpu_thread(void) {}
void hv_vm_cpu_qos(void) {}

int hv_vm_run_cpu0(void) {
    if (!machine_live) return -1;
    /* The real build calls hv_run(the machine's CPU 0) here, which enters the
       JIT-translated guest code. Until a ROM and userspace are supplied, this
       returns immediately so the tool compiles and runs as a skeleton. */
    fprintf(stderr,
            "[henge-xcode] hv_vm_run_cpu0: no guest code loaded yet "
            "(supply an AVPBooter ROM and a macOS userspace image to boot).\n");
    return 0; /* HV_EXIT_HALT == 0 */
}

void hv_vm_stop(void) { machine_live = 0; }

int hv_vm_pause(void) { return -1; }
int hv_vm_finish_pause(void) { return -1; }
int hv_vm_paused(void) { return 0; }
int hv_vm_continue(void) { return -1; }
int hv_vm_pause_clean(void) { return -1; }
uint64_t hv_vm_paused_counter(void) { return 0; }
uint64_t hv_vm_resume_counter(uint64_t counter, int64_t wall_ns) {
    (void)counter; (void)wall_ns; return 0;
}
int64_t hv_vm_paused_wall_ns(void) { return 0; }

void hv_vm_link_flap(void) {}
void hv_vm_flush_disks(void) {
    if (root_disk_open) hv_disk_flush(&root_disk);
}

int hv_vm_disk_identity(char *out, size_t n) {
    if (!out || n == 0) return -1;
    snprintf(out, n, "henge-xcode-root");
    return 0;
}

const char *hv_vm_reason_name(int reason) {
    switch (reason) {
        case 0: return "halted";
        case 1: return "powered off";
        case 2: return "fatal";
        default: return "unknown";
    }
}

/* Input (unused by a headless build). */
void hv_vm_key(uint16_t code, int down) { (void)code; (void)down; }
void hv_vm_key_hid(uint8_t usage, int down) { (void)usage; (void)down; }
void hv_vm_mouse_move(int dx, int dy) { (void)dx; (void)dy; }
void hv_vm_mouse_button(int button, int down) { (void)button; (void)down; }
void hv_vm_mouse_wheel(int dy) { (void)dy; }
void hv_vm_mouse_hwheel(int dx) { (void)dx; }
void hv_vm_touch(int id, int phase, int x, int y, uint32_t ts_ms) {
    (void)id; (void)phase; (void)x; (void)y; (void)ts_ms;
}
void hv_vm_touch_frame(uint32_t ts_ms) { (void)ts_ms; }
void hv_vm_touch_button(int down) { (void)down; }
int hv_vm_pointer(int *x, int *y) { (void)x; (void)y; return -1; }
int hv_vm_snapshot(uint8_t *bgra, int width, int height) {
    (void)bgra; (void)width; (void)height; return -1;
}
