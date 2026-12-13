#ifndef HENGE_XCODE_IOS_JIT_H
#define HENGE_XCODE_IOS_JIT_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#define HENGE_EXPORT __attribute__((visibility("default")))

typedef struct {
    uint8_t *rw_addr;   /* writable alias  -- emit code here            */
    uint8_t *rx_addr;   /* executable alias -- branch here              */
    size_t   size;
} HengeDualMapping;

/* Install SIGTRAP/SIGBUS guards so an unanswered brk degrades instead of
   killing the process. Call once, early, before any JIT allocation. */
HENGE_EXPORT void henge_ios_jit_install_trap_handler(void);

/* Allocate one dual-mapped region of `bytes`. Returns NULL rw_addr on failure. */
HENGE_EXPORT HengeDualMapping henge_ios_jit_allocate(size_t bytes);

/* Claim the JIT region now, at app launch, and hold it until QEMU asks. */
HENGE_EXPORT bool henge_ios_jit_prewarm(size_t bytes);

/* Release a mapping obtained from henge_ios_jit_allocate(). */
void henge_ios_jit_release(HengeDualMapping *m);

/* Tell StikDebug to detach. RX mappings already obtained stay valid. */
HENGE_EXPORT void henge_ios_jit_detach(void);

/* True once a successful allocation has happened -- JIT is genuinely live. */
HENGE_EXPORT bool henge_ios_jit_is_available(void);

/* Whether this process can execute memory it wrote itself (MAP_JIT route). */
HENGE_EXPORT bool henge_ios_jit_mapjit_works(void);

/* Called when StikDebug/StikJIT attaches and can service traps. Tries prewarm
   again so the JIT region can be granted on TXM devices. */
HENGE_EXPORT void henge_ios_jit_notify_debugger_attached(void);

#endif
