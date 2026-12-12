#ifndef HENGE_XCODE_XCODE_SHIM_H
#define HENGE_XCODE_XCODE_SHIM_H

#include <stddef.h>

/* A tiny Foundation/AppKit subset that Xcode's build tools actually use,
   answered by the host instead of by a real macOS framework.
   
   Henge's full tl/shim/appkit was removed because it exists to draw Mac
   windows on iOS. Building an app needs almost none of it; what remains is
   process launch, logging and a handful of Foundation primitives.
*/

/* Launch a process from inside the guest (posix_spawn). `path`, `argv` and
   `envp` are guest-virtual pointers. Returns the child pid or -1. */
int xcode_spawn(const char *path, int argc, const char **argv, const char **envp);

/* Log a line from inside the guest to the host console. */
void xcode_log(const char *line);

#endif
