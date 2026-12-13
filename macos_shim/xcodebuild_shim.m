#import "personality.h"

#include <stdio.h>
#include <string.h>

/* xcodebuild shim: recognizes xcodebuild flags and re-issues them as host
   clang / swiftc invocations. Logs each invocation so missing tool mappings
   are discoverable. */

int xcodebuild_shim(int argc, const char **argv) {
    fprintf(stderr, "[henge-xcode xcodebuild]");
    for (int i = 0; i < argc; i++) fprintf(stderr, " %s", argv[i]);
    fprintf(stderr, "\n");

    const char *project = NULL, *scheme = NULL, *config = "Debug";
    for (int i = 0; i < argc; i++) {
        if (strcmp(argv[i], "-project") == 0 && i + 1 < argc) project = argv[++i];
        else if (strcmp(argv[i], "-scheme") == 0 && i + 1 < argc) scheme = argv[++i];
        else if (strcmp(argv[i], "-configuration") == 0 && i + 1 < argc) config = argv[++i];
    }

    if (project) {
        fprintf(stderr, "[henge-xcode xcodebuild] project=%s scheme=%s config=%s\n",
                project, scheme ? scheme : "(none)", config);
    }

    /* Stub: no host toolchain mapping yet. Return success so the build
       pipeline can proceed and reveal what tools are actually needed. */
    fprintf(stderr, "[henge-xcode xcodebuild] stub: no host toolchain mapping yet\n");
    return 0;
}
