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

/* Allocate one dual-mapped region of `bytes`. On iOS 27 (TXM) this uses the
   StikDebug BreakGetJITMapping breakpoint RPC; on other iOS versions it uses
   MAP_JIT. Returns NULL rw_addr on failure. */
HENGE_EXPORT HengeDualMapping henge_ios_jit_allocate(size_t bytes);

/* Claim the JIT region up front (size in bytes; the engine asks for the same).
   Returns true on success. */
HENGE_EXPORT bool henge_ios_jit_prewarm(size_t bytes);

/* Release a mapping obtained from henge_ios_jit_allocate(). */
void henge_ios_jit_release(HengeDualMapping *m);

/* Tell StikDebug to detach. RX mappings already obtained stay valid. */
HENGE_EXPORT void henge_ios_jit_detach(void);

/* True once a successful allocation has happened -- JIT is genuinely live. */
HENGE_EXPORT bool henge_ios_jit_is_available(void);

/* Whether this process can execute memory it wrote itself (MAP_JIT route). */
HENGE_EXPORT bool henge_ios_jit_mapjit_works(void);

/* Called when StikDebug/StikJIT attaches (iOS 27 TXM). Retries prewarm now
   that a trap servicer can answer brk #0xf00d. */
HENGE_EXPORT void henge_ios_jit_notify_debugger_attached(void);

#endif
