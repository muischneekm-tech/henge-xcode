#include "vm.h"
#include "disk.h"

#include "machine.h"
#include "serial.h"
#include "timer.h"
#include "platform.h"
#include "cfg.h"
#include "gicv3.h"
#include "pcie.h"
#include "virtio.h"
#include "virtio_blk.h"
#include "vmapple.h"

#include "personality.h"
#include "codesign_stub.h"
#include "xcodebuild_shim.h"

#include <errno.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static volatile int keep_running = 1;
static void on_signal(int sig) { (void)sig; keep_running = 0; }

static void usage(const char *prog) {
    fprintf(stderr,
            "usage: %s --disk <macos disk image> [--rom <AVPBooter bin>] "
            "[--project <app folder>] [--scheme <scheme>]\n"
            "       [--ram <mb>] [--cpus <n>] [--log]\n"
            "  --disk   macOS userspace/disk image (Apple's; not included in this fork)\n"
            "  --rom    AVPBooter ROM binary (Apple's; required to boot)\n"
            "  --project app folder to open with xcodebuild inside the emulation\n"
            "  --scheme  scheme to build (default: the first one found)\n"
            "  --ram     guest RAM in MB (default 8192)\n"
            "  --cpus    guest CPUs (default 4)\n"
            "  --log     log unknown syscalls and devices\n",
            prog);
}

int main(int argc, char **argv) {
    const char *disk_path = NULL;
    const char *rom_path = NULL;
    const char *project = NULL;
    const char *scheme = NULL;
    uint64_t ram_mb = 8192;
    int ncpus = 4;
    int log = 0;

    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "--disk") && i + 1 < argc) disk_path = argv[++i];
        else if (!strcmp(argv[i], "--rom") && i + 1 < argc) rom_path = argv[++i];
        else if (!strcmp(argv[i], "--project") && i + 1 < argc) project = argv[++i];
        else if (!strcmp(argv[i], "--scheme") && i + 1 < argc) scheme = argv[++i];
        else if (!strcmp(argv[i], "--ram") && i + 1 < argc) ram_mb = strtoull(argv[++i], NULL, 0);
        else if (!strcmp(argv[i], "--cpus") && i + 1 < argc) ncpus = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--log")) log = 1;
        else { usage(argv[0]); return 2; }
    }

    if (!disk_path || !rom_path) { usage(argv[0]); return 2; }

    personality_init();

    signal(SIGINT, on_signal);
    signal(SIGTERM, on_signal);

    HvVmConfig vc = {0};
    vc.rom = rom_path;
    vc.disk = disk_path;
    vc.aux = NULL;          /* no auxiliary storage: a single root disk */
    vc.aux_offset = 0;
    vc.ecid = 0;            /* filled from the disk / ROM identity */
    vc.seed = 0;
    vc.ram_mb = ram_mb;
    vc.ncpus = ncpus;
    vc.log = log;
    vc.no_net = 1;          /* Xcode builds offline against a local project folder */
    vc.no_sound = 1;        /* no audio device needed for a build */
    vc.installer = 0;       /* boot an installed macOS, not the installer */
    vc.serial = "HENGE-XCODE"; /* reported serial for "About This Mac" */

    char err[256];
    if (hv_vm_create(&vc, err, sizeof err) != 0) {
        fprintf(stderr, "henge-xcode: %s\n", err);
        return 1;
    }

    HvMachine *m = hv_vm_machine();
    m->log = log;
    m->trace = 0;

    fprintf(stderr,
            "[henge-xcode] machine ready: %llu MB RAM, %d CPUs\n"
            "  disk : %s\n"
            "  rom  : %s\n"
            "[henge-xcode] to build:  xcodebuild --project %s --scheme %s\n",
            (unsigned long long)ram_mb, ncpus, disk_path, rom_path,
            project ? project : "(none)", scheme ? scheme : "(none)");

    /* Run CPU 0 on the calling thread; the other CPUs and the 1 ms kicker start
       on their own threads. Returns when the machine halts. */
    int reason = hv_vm_run_cpu0();
    fprintf(stderr, "[henge-xcode] stopped: %s\n", hv_vm_reason_name(reason));

    hv_vm_destroy();
    return reason == 0 ? 0 : 1;
}
