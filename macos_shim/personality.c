#include "personality.h"

#include <errno.h>
#include <stdio.h>
#include <string.h>

/* Guest errno, kept in a thread-local so the translated guest code can read
   it through the shim (mirrors macOS's __error). */
static __thread int guest_errno = 0;

static int logged_syscalls = 0;

static void log_first(const char *kind, uint64_t number) {
    if (logged_syscalls < 64) {
        fprintf(stderr, "[henge-xcode personality] %s %llu (stub)\n",
                kind, (unsigned long long)number);
    }
    logged_syscalls++;
}

int personality_init(void) {
    guest_errno = 0;
    return 0;
}

int64_t personality_syscall(uint64_t number,
                            uint64_t a1, uint64_t a2, uint64_t a3,
                            uint64_t a4, uint64_t a5, uint64_t a6) {
    log_first("syscall", number);

    /* The syscalls Xcode's build tools need most. Everything else is ENOSYS,
       which is exactly what tells us what to implement next. */
    switch (number) {
        case 0:  /* syscall */ return -1;
        case 20: /* getpid  */ return (int64_t)getpid();
        case 21: /* fstat */ return -1;
        case 78: /* gettimeofday */ return 0;
        case 269:/* clock_gettime */ return 0;
        default:
            guest_errno = ENOSYS;
            return -1;
    }
}

const char *personality_map_install_name(const char *install_name,
                                         char *buf, size_t len) {
    (void)install_name; (void)buf; (void)len;
    return NULL; /* no host library mapping yet; shims answer instead */
}

void *personality_lookup(const char *symbol) {
    (void)symbol;
    return NULL; /* no personality-provided symbols yet */
}
