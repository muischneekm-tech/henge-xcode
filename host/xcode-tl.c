/* Henge-Xcode: TL-only entry point. Loads macOS build tools (clang, swiftc,
   xcodebuild, codesign) directly through the Mach-O translation layer and runs
   them on iOS through the JIT. No VM, no ROM, no disk image — just the build
   tools you already have. */

#include "tl_loader.h"
#include "personality.h"
#include "codesign_stub.h"
#include "xcodebuild_shim.h"
#include "../tl/shim/xcode/xcode_shim.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

extern char **environ;

static TlHost host;

static const char *map_install_name(const char *install_name,
                                    char *buf, size_t len) {
    /* Map macOS framework install names to iOS equivalents or shims */
    if (strstr(install_name, "AppKit") ||
        strstr(install_name, "Carbon")) {
        return NULL; /* answered by shims */
    }
    if (strstr(install_name, "Foundation")) {
        snprintf(buf, len, "/System/Library/Frameworks/Foundation.framework/Foundation");
        return buf;
    }
    if (strstr(install_name, "CoreFoundation")) {
        snprintf(buf, len, "/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation");
        return buf;
    }
    return NULL;
}

static void *shim_lookup(const char *install_name, const char *symbol) {
    /* Answer symbols from our shim layer first */
    if (strcmp(symbol, "xcode_spawn") == 0) return (void *)xcode_spawn;
    if (strcmp(symbol, "xcode_log") == 0) return (void *)xcode_log;
    if (strcmp(symbol, "codesign_stub_sign") == 0) return (void *)codesign_stub_sign;
    if (strcmp(symbol, "xcodebuild_shim") == 0) return (void *)xcodebuild_shim;
    return NULL;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr,
                "usage: henge-xcode <clang|swiftc|xcodebuild|codesign> [args...]\n");
        return 2;
    }

    personality_init();

    /* Configure the TL host */
    memset(&host, 0, sizeof host);
    host.map_install_name = map_install_name;
    host.shim_lookup = shim_lookup;
    host.soft_missing = 1;   /* don't crash on missing symbols */
    host.no_processes = 1;   /* iOS: no new processes */
    host.processes_as_threads = 1; /* spawn runs in-process */

    /* Load the requested macOS tool */
    char err[512];
    TlImage *image = tl_load(&host, argv[1], err, sizeof err);
    if (!image) {
        fprintf(stderr, "henge-xcode: cannot load %s: %s\n", argv[1], err);
        return 1;
    }

    /* Run the tool's main with remaining arguments */
    const char **new_argv = malloc(sizeof(char *) * (argc - 1 + 1));
    new_argv[0] = argv[1];
    for (int i = 2; i < argc; i++) new_argv[i - 1] = argv[i];
    new_argv[argc - 1] = NULL;

    int rc = tl_run_main(image, argc - 1, new_argv, (const char **)environ);
    free(new_argv);

    return rc;
}
