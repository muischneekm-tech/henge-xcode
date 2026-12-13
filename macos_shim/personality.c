#include "personality.h"

#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>
#include <time.h>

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

    switch (number) {
        case 20:  /* getpid */ return (int64_t)getpid();
        case 78:  /* gettimeofday */ return 0;
        case 269: /* clock_gettime */ return 0;
        case 3:   /* read */ return (int64_t)read((int)a1, (void *)a2, (size_t)a3);
        case 4:   /* write */ return (int64_t)write((int)a1, (const void *)a2, (size_t)a3);
        case 5:   /* open */ return (int64_t)open((const char *)a1, (int)a2);
        case 6:   /* close */ return (int64_t)close((int)a1);
        default:
            guest_errno = ENOSYS;
            return -1;
    }
}

const char *personality_map_install_name(const char *install_name,
                                         char *buf, size_t len) {
    (void)install_name; (void)buf; (void)len;
    return NULL; /* shims answer instead */
}

void *personality_lookup(const char *symbol) {
    (void)symbol;
    return NULL;
}
