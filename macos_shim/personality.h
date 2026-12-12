#ifndef HENGE_XCODE_PERSONALITY_H
#define HENGE_XCODE_PERSONALITY_H

#include <stddef.h>
#include <stdint.h>

/* The minimal macOS personality: the syscalls and library entry points that
   Xcode's build pipeline actually makes, answered by forwarding to the host
   macOS instead of by a Darwin kernel.
   
   Every function logs its call the first time, so running Xcode inside the
   emulation reveals the missing shim set one at a time. Anything not listed
   here returns ENOSYS.

   This is deliberately small: Xcode links against dozens of frameworks, but
   building an app only needs a fraction of them (file I/O, process spawn,
   clocks, a little networking for package resolution, code signing).
*/

/* One-time setup: map host paths, install the errno location and signal
   handling the guest expects. Returns 0, or -1. */
int personality_init(void);

/* A guest macOS syscall. `number` is the macOS syscall number; a1..a6 are the
   six register arguments (guest virtual pointers where applicable). Returns the
   guest-visible result, or -1 with the guest errno set. */
int64_t personality_syscall(uint64_t number,
                            uint64_t a1, uint64_t a2, uint64_t a3,
                            uint64_t a4, uint64_t a5, uint64_t a6);

/* Resolve a macOS install name (e.g. /System/Library/Frameworks/Foundation.framework/Foundation)
   to a host library path for dlopen, or NULL when the host has no such library
   (then a shim answers the symbol). */
const char *personality_map_install_name(const char *install_name,
                                         char *buf, size_t len);

/* Look up a symbol this personality provides itself (codesign, spawn, …),
   before the real library is tried. Returns NULL when not provided. */
void *personality_lookup(const char *symbol);

#endif
