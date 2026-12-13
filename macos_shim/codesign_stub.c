#include "personality.h"

#include <stdio.h>
#include <string.h>

/* Ad-hoc code-signing stub. Accepts any Mach-O and records the intent.
   Real App Store signing is not supported. */
int codesign_stub_sign(const char *path, const char *identity) {
    (void)identity;
    fprintf(stderr, "[henge-xcode codesign] ad-hoc sign %s\n", path ? path : "(null)");
    if (!path || !*path) return -1;
    return 0;
}
