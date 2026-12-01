#ifndef ROSE_SHELL_SYSTEM_FONTS_H_
#define ROSE_SHELL_SYSTEM_FONTS_H_

#include <flutter_linux/flutter_linux.h>

// Answers the `rose/system_fonts` channel: the desktop's interface and
// monospace font families, and the installed families. The returned
// channel must stay referenced while the view lives.
FlMethodChannel* system_fonts_channel_new(FlBinaryMessenger* messenger);

#endif  // ROSE_SHELL_SYSTEM_FONTS_H_
