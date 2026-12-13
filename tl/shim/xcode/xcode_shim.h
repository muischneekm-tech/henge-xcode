#ifndef HENGE_XCODE_XCODE_SHIM_H
#define HENGE_XCODE_XCODE_SHIM_H

#include <stddef.h>

/* Minimal Foundation/AppKit subset for Xcode's build tools, answered by the
   host iOS instead of real macOS frameworks. */

int xcode_spawn(const char *path, int argc, const char **argv, const char **envp);
void xcode_log(const char *line);

#endif
