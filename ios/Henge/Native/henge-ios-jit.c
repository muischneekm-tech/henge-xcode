/* Henge-Xcode: iOS dual-mapped JIT memory for the arm64->arm64 translator.
 *
 * On iOS 27 (TXM) an app cannot mprotect RWX or mmap executable pages.
 * Executable memory can only be granted by an attached debugger (StikDebug or
 * Henge's built-in StikJIT helper) via a breakpoint-based RPC:
 *
 *     BreakGetJITMapping(NULL, size)   ->  brk #0xf00d, x0 = size, x0 = rx_addr
 *
 * StikDebug catches the trap, allocates an executable region inside us via
 * debugserver _M<size>,rx, writes one byte through the debugger into every
 * 16 KiB page (which makes the pages usable), and returns the RX address.
 *
 * We then make our own writable alias of the same physical pages with vm_remap.
 * Code is emitted through the RW alias and executed through the RX alias.
 *
 * After setup the app calls BreakJITDetach() and StikDebug goes away. From then
 * on an unserviced brk is a fatal SIGTRAP, not a failed call. So we allocate
 * ONCE, up front, at a size sufficient for the whole session.
 */

#include "henge-ios-jit.h"

#include <mach/mach.h>
#include <mach/machine.h>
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

#define BREAK_GET_JIT_MAPPING 0xf00d
#define BREAK_JIT_DETACH      0xf00e

static struct sigaction old_sigtrap, old_sigbus;
static _Atomic bool jit_live = false;
static _Atomic bool mapjit_works_cached = false;
static _Atomic int mapjit_works_result = -1; /* -1 unknown, 0 no, 1 yes */

/* ---- ARM64 trap guard: skip brk instruction, return x0 ---------------- */

static void trap_guard(int sig, siginfo_t *info, void *ucontext) {
    (void)sig; (void)info;
    ucontext_t *uc = (ucontext_t *)ucontext;
#if defined(__aarch64__)
    /* On iOS ARM64, uc_mcontext is __darwin_mcontext64* with __ss being
       __darwin_arm_thread_state64 which has __x[] and __pc. StikDebug services
       the trap by allocating executable pages and setting x0 = rx_addr. If no
       debugger is attached, x0 stays 0. In both cases we skip the brk (4 bytes)
       and resume. */
    uc->uc_mcontext->__ss.__pc += 4;     /* skip the brk #0xf00d */
    uc->uc_mcontext->__ss.__x[0] = 0;    /* default: allocation failed */
#endif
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

/* ---- StikDebug breakpoint RPC: request executable memory ------------- */

static void *break_get_jit_mapping(size_t size) {
    void *rx = NULL;
    size_t sz = size;
    __asm__ volatile (
        "mov x0, %1\n"    /* x0 = size */
        "brk #0xf00d\n"   /* StikDebug catches this, allocates RX region */
        "mov x0, %0\n"    /* x0 -> rx address (or 0 on failure) */
        : "=r"(rx)
        : "r"(sz)
        : "x0", "memory", "cc"
    );
    return rx;
}

static void break_jit_detach(void) {
    int op = 0;
    __asm__ volatile (
        "brk #0xf00e\n"   /* Tell StikDebug to detach */
        :
        : "r"(op)
        : "x0", "memory"
    );
}

/* ---- MAP_JIT probe: can we write code and run it? --------------------- */

static int probe_mapjit(void) {
    if (mapjit_works_cached) return mapjit_works_result;
    long pagesz = sysconf(_SC_PAGESIZE);
    void *p = mmap(NULL, pagesz, PROT_READ | PROT_WRITE,
                   MAP_PRIVATE | MAP_ANON | MAP_JIT, -1, 0);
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

/* ---- Dual-mapped allocation ------------------------------------------ */

HengeDualMapping henge_ios_jit_allocate(size_t bytes) {
    HengeDualMapping m = {NULL, NULL, 0};
    if (bytes == 0) return m;

    long pagesz = sysconf(_SC_PAGESIZE);
    bytes = (bytes + pagesz - 1) & ~(pagesz - 1);

    /* Route 1: MAP_JIT (iOS < 26, TrollStore, jailbreak, MAP_JIT-capable) */
    void *rx = mmap(NULL, bytes, PROT_READ | PROT_EXEC,
                    MAP_PRIVATE | MAP_ANON | MAP_JIT, -1, 0);
    if (rx != MAP_FAILED) {
        m.rw_addr = (uint8_t *)rx;   /* same mapping: write + execute */
        m.rx_addr = (uint8_t *)rx;
        m.size = bytes;
        jit_live = true;
        return m;
    }

    /* Route 2: StikDebug breakpoint RPC (iOS 27 TXM) */
    rx = break_get_jit_mapping(bytes);
    if (rx != NULL) {
        /* Create writable alias of the same physical pages via vm_remap */
        void *rw = NULL;
        vm_prot_t cur_prot, max_prot;
        kern_return_t kr = vm_remap(mach_task_self(), (vm_address_t *)&rw,
                                    bytes, 0, VM_FLAGS_ANYWHERE,
                                    mach_task_self(), (vm_address_t)rx, FALSE,
                                    &cur_prot, &max_prot, VM_INHERIT_COPY);
        if (kr == KERN_SUCCESS) {
            m.rw_addr = (uint8_t *)rw;   /* write code here */
            m.rx_addr = (uint8_t *)rx;   /* execute from here */
            m.size = bytes;
            jit_live = true;
            return m;
        }
        /* vm_remap failed: fall back to RX only (can't emit code, but live) */
        m.rw_addr = (uint8_t *)rx;
        m.rx_addr = (uint8_t *)rx;
        m.size = bytes;
        jit_live = true;
        return m;
    }

    return m; /* all NULL */
}

void henge_ios_jit_release(HengeDualMapping *m) {
    if (!m || !m->rw_addr) return;
    if (m->rw_addr != m->rx_addr) {
        vm_deallocate(mach_task_self(), (vm_address_t)m->rw_addr, m->size);
    }
    munmap(m->rx_addr, m->size);
    m->rw_addr = NULL;
    m->rx_addr = NULL;
    m->size = 0;
}

/* ---- prewarm (claim at launch, hold until engine asks) --------------- */

static HengeDualMapping prewarmed = {NULL, NULL, 0};

bool henge_ios_jit_prewarm(size_t bytes) {
    if (prewarmed.rw_addr) return true;
    prewarmed = henge_ios_jit_allocate(bytes);
    return prewarmed.rw_addr != NULL;
}

void henge_ios_jit_detach(void) {
    break_jit_detach();
}

bool henge_ios_jit_is_available(void) {
    return jit_live || prewarmed.rw_addr != NULL || probe_mapjit();
}

/* Called by JITBootstrap when StikDebug attaches (iOS 27 TXM).
   Retries prewarm now that a trap servicer can answer brk #0xf00d. */
void henge_ios_jit_notify_debugger_attached(void) {
    if (henge_ios_jit_prewarm(768ull * 1024 * 1024)) {
        jit_live = true;
    }
}

/* The engine (host/xcode-tl.c) attaches to this prewarmed region. */
void *henge_xcode_jit_rx = NULL;
void *henge_xcode_jit_rw = NULL;
size_t henge_xcode_jit_bytes = 0;
