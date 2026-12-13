// Henge-Xcode bridging header: Objective-C view of the C engine and JIT.
#ifndef HENGE_XCODE_BRIDGE_H
#define HENGE_XCODE_BRIDGE_H

#include "tl_loader.h"
#include "personality.h"
#include "Native/henge-ios-jit.h"

/* Load a macOS Mach-O executable and run its main with args.
   Returns the tool's exit code, or -1 on failure. */
int henge_tl_run_tool(const char *tool_path, int argc, const char **argv);

#endif
