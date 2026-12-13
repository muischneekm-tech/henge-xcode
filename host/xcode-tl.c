/* Henge-Xcode: TL-only entry point. Loads macOS build tools (clang, swiftc,
   xcodebuild, codesign) directly through the Mach-O translation layer and runs
   them on iOS through the JIT. No VM, no ROM, no disk image — just the build
   tools you already have.
   
   Called from Swift via the bridging header (Henge/HengeBridge.h).
   No main() here — HengeApp.swift's @main is the iOS app entry point.
 */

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
    (void)install_name;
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
    (void)install_name;
    if (strcmp(symbol, "xcode_spawn") == 0) return (void *)xcode_spawn;
    if (strcmp(symbol, "xcode_log") == 0) return (void *)xcode_log;
    if (strcmp(symbol, "codesign_stub_sign") == 0) return (void *)codesign_stub_sign;
    if (strcmp(symbol, "xcodebuild_shim") == 0) return (void *)xcodebuild_shim;
    return NULL;
}

/* Load a macOS Mach-O executable and run its main with args.
   Returns the tool's exit code, or -1 on failure. */
int henge_tl_run_tool(const char *tool_path, int argc, const char **argv) {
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
    TlImage *image = tl_load(&host, tool_path, err, sizeof err);
    if (!image) {
        fprintf(stderr, "henge-xcode: cannot load %s: %s\n", tool_path, err);
        return 1;
    }

    /* Build argv with tool name as argv[0] */
    const char **new_argv = malloc(sizeof(char *) * (argc + 1));
    new_argv[0] = tool_path;
    for (int i = 0; i < argc; i++) new_argv[i + 1] = argv[i];
    new_argv[argc + 1] = NULL;

    int rc = tl_run_main(image, argc + 1, new_argv, (const char **)environ);
    free(new_argv);

    return rc;
}
