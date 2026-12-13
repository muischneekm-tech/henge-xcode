#ifndef HENGE_XCODE_XCODEBUILD_SHIM_H
#define HENGE_XCODE_XCODEBUILD_SHIM_H

/* Shim for xcodebuild invocations inside the TL-emulated macOS. */
int xcodebuild_shim(int argc, const char **argv);

#endif
