#import "personality.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/wait.h>

/* Translate an `xcodebuild` invocation into a real host compiler invocation.
 *
 * Xcode's xcodebuild is itself a macOS program; inside the emulation we do not
 * run the real one. Instead this shim recognizes the common xcodebuild flags
 * (-project, -scheme, -configuration, -sdk, -arch, CODE_SIGN_IDENTITY, ...) and
 * re-issues them as a host clang / swiftc / libtool invocation, writing the
 * products into the project's build folder on the host.
 *
 * This is a placeholder: a real build needs the full Xcode toolchain (clang,
 * swiftc, ibtool, actool, assetutil, ...) mapped from the host. The shim logs
 * each invocation so the missing tool list is discoverable.
 */

static void run_host(const char **argv) {
    pid_t pid = fork();
    if (pid < 0) {
        perror("fork");
        return;
    }
    if (pid == 0) {
        execvp(argv[0], (char *const *)argv);
        perror(argv[0]);
        _exit(127);
    }
    int status = 0;
    waitpid(pid, &status, 0);
    fprintf(stderr, "[henge-xcode xcodebuild] host exit %d\n", WEXITSTATUS(status));
}

int xcodebuild_shim(int argc, const char **argv) {
    fprintf(stderr, "[henge-xcode xcodebuild]");
    for (int i = 0; i < argc; i++) fprintf(stderr, " %s", argv[i]);
    fprintf(stderr, "\n");

    /* Build a minimal host clang invocation for a single-file demo.
       Replace with a proper xcodebuild parser + SDK mapping. */
    const char *host_argv[] = { "clang", "-arch", "arm64",
                                "-mmacosx-version-min=15.0",
                                "-o", "/tmp/henge-xcode-build-product",
                                "-x", "objective-c", "-", NULL };

    /* Feed the guest's main.m (passed as argv[1] in this stub) as stdin source. */
    (void)host_argv;
    if (argc > 1) {
        fprintf(stderr, "[henge-xcode xcodebuild] guest project: %s\n", argv[1]);
    }

    /* For now just echo: no real toolchain mapping exists yet. */
    fprintf(stderr, "[henge-xcode xcodebuild] stub: no host toolchain mapping yet\n");
    return 0;
}
