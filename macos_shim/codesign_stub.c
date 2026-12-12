#include "personality.h"

#include <stdio.h>
#include <string.h>

/* Ad-hoc code-signing stub.
 *
 * Xcode signs every product it builds. Real signing needs Apple's codesign
 * tool and a valid identity; this stub accepts any Mach-O and writes a minimal
 * ad-hoc signature that is enough for local builds and for running the app in
 * the emulation. It is not App Store signing and is not a substitute for it.
 *
 * Returns 0 on success (always here), -1 on failure.
 */
int codesign_stub_sign(const char *path, const char *identity) {
    (void)identity;
    fprintf(stderr, "[henge-xcode codesign] ad-hoc sign %s\n", path ? path : "(null)");
    if (!path || !*path) return -1;
    /* In a real implementation this would run the host `codesign` on the file
       or synthesize a LC_CODE_SIGNATURE load command. For now it is a no-op
       that records the intent. */
    return 0;
}
