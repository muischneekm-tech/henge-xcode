#ifndef HENGE_XCODE_PERSONALITY_H
#define HENGE_XCODE_PERSONALITY_H

#include <stddef.h>
#include <stdint.h>

/* Minimal macOS personality for build tools: the syscalls and library entry
   points that clang/swiftc/xcodebuild actually make, answered by forwarding
   to the host iOS instead of by a Darwin kernel. */

int personality_init(void);
int64_t personality_syscall(uint64_t number,
                            uint64_t a1, uint64_t a2, uint64_t a3,
                            uint64_t a4, uint64_t a5, uint64_t a6);
const char *personality_map_install_name(const char *install_name,
                                         char *buf, size_t len);
void *personality_lookup(const char *symbol);

#endif
