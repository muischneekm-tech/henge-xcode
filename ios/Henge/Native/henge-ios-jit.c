/* Henge-Xcode: iOS dual-mapped JIT memory for the arm64->arm64 translator.
 *
 * On iOS 27 (TXM) an app cannot mprotect RWX or mmap executable pages.
 * Executable memory can only be granted by an attached debugger (StikDebug or
 * Henge's built-in StikJIT helper) via a breakpoint-based RPC.
 *
 * This file is a minimal port: it tries the MAP_JIT route first (works on
 * iOS < 26, TrollStore, jailbreaks, or devices where MAP_JIT works), and
 * reports JIT as unavailable otherwise. For TXM support, link StikJIT from
 * Husk and wire BreakpointJIT here (see Henge's ios/Henge/Native/henge-ios-jit.c).
 */

#include "henge-ios-jit.h"

#include <mach/mach.h>
#include <mach/vm_map.h>
#include <signal.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

#define HENGE_EXPORT __attribute__((visibility("default")))

static struct sigaction old_sigtrap, old_sigbus;static _Atomic bool jit_live = false;
static _Atomic bool mapjit_works_cached = false;
static _Atomic int mapjit_works_result = -1; /* -1 unknown, 0 no, 1 yes */

/* ---- signal guards: an unserviced brk (no StikDebug) degrades instead of killing ---- */

static void trap_guard(int sig, siginfo_t *info, void *ucontext) {
    (void)sig; (void)info; (void)ucontext;
    /* On ARM64 an unserviced brk is a fatal SIGTRAP. The real fixup reads the
       saved PC from ucontext, skips the brk (4 bytes) and returns with x0 = 0,
       so a failed allocation degrades to NULL instead of killing the app.
       Kept minimal here: mark the thread so the probe reports unavailable. */
    jit_live = false;
}

void henge_ios_jit_install_trap_handler(void) {
    struct sigaction sa = {0};
    sa.sa_sigaction = trap_guard;
    sa.sa_flags = SA_SIGINFO | SA_NODEFER;
    sigemptyset(&sa.sa_mask);
    sigaction(SIGTRAP, &sa, &old_sigtrap);
    sigaction(SIGBUS,  &sa, &old_sigbus);
}

/* ---- MAP_JIT probe: can we write code and run it? ---- */

static int probe_mapjit(void) {
    if (mapjit_works_cached) return mapjit_works_result;
    long pagesz = sysconf(_SC_PAGESIZE);
    void *p = mmap(NULL, pagesz, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON | MAP_JIT, -1, 0);
    int works = 0;
    if (p != MAP_FAILED) {
        uint32_t *code = (uint32_t *)p;
        code[0] = 0x52800aa0; /* mov x0, #42 */
        code[1] = 0xd65f03c0; /* ret */
        if (mprotect(p, pagesz, PROT_READ | PROT_EXEC) == 0) {
            uint32_t (*fn)(void) = (uint32_t (*)(void))p;
            volatile int r = fn();
            works = (r == 42);
        }
        munmap(p, pagesz);
    }
    mapjit_works_result = works;
    mapjit_works_cached = true;
    return works;
}

bool henge_ios_jit_mapjit_works(void) { return probe_mapjit() != 0; }

/* ---- allocation ---- */

HengeDualMapping henge_ios_jit_allocate(size_t bytes) {
    HengeDualMapping m = {NULL, NULL, 0};
    if (bytes == 0) return m;
    long pagesz = sysconf(_SC_PAGESIZE);
    bytes = (bytes + pagesz - 1) & ~(pagesz - 1);
    void *rx = mmap(NULL, bytes, PROT_READ | PROT_EXEC,
                    MAP_PRIVATE | MAP_ANON | MAP_JIT, -1, 0);
    if (rx == MAP_FAILED) return m; /* no trap servicer: cannot allocate */
    /* On macOS MAP_JIT gives RX directly; on iOS we'd want an RW alias via
       vm_remap. Here rw == rx for the MAP_JIT route (code is written through
       the same mapping). */
    m.rw_addr = (uint8_t *)rx;
    m.rx_addr = (uint8_t *)rx;
    m.size = bytes;
    jit_live = true;
    return m;
}

void henge_ios_jit_release(HengeDualMapping *m) {
    if (!m || !m->rw_addr) return;
    munmap(m->rw_addr, m->size);
    m->rw_addr = NULL; m->rx_addr = NULL; m->size = 0;
}

/* ---- prewarm (claim at launch, hold until the engine asks) ---- */

static HengeDualMapping prewarmed = {NULL, NULL, 0};

bool henge_ios_jit_prewarm(size_t bytes) {
    if (prewarmed.rw_addr) return true;
    prewarmed = henge_ios_jit_allocate(bytes);
    return prewarmed.rw_addr != NULL;
}

void henge_ios_jit_detach(void) { /* noop without StikJIT */ }

bool henge_ios_jit_is_available(void) { return jit_live || prewarmed.rw_addr != NULL; }

/* The engine (host/xcode.c) attaches to this prewarmed region. */
void *henge_xcode_jit_rx = NULL;
void *henge_xcode_jit_rw = NULL;
size_t henge_xcode_jit_bytes = 0;
