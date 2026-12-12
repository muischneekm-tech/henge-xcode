#import "xcode_shim.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/wait.h>

/* Tiny Foundation/AppKit subset for Xcode's build tools. */

/* Launch a process from inside the guest (posix_spawn). */
int xcode_spawn(const char *path, int argc, const char **argv, const char **envp) {
    fprintf(stderr, "[henge-xcode xcode-shim] spawn %s", path ? path : "(null)");
    for (int i = 0; i < argc; i++) fprintf(stderr, " %s", argv[i] ? argv[i] : "(null)");
    fprintf(stderr, "\n");

    pid_t pid = fork();
    if (pid < 0) return -1;
    if (pid == 0) {
        if (envp) execve(path, (char *const *)argv, (char *const *)envp);
        else      execvp(path, (char *const *)argv);
        _exit(127);
    }
    int status = 0;
    waitpid(pid, &status, 0);
    return WIFEXITED(status) ? WEXITSTATUS(status) : -1;
}

/* Log a line from inside the guest. */
void xcode_log(const char *line) {
    fprintf(stderr, "[guest] %s\n", line ? line : "(null)");
}
