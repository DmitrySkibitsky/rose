#ifndef ROSE_SHELL_PLUGIN_H_
#define ROSE_SHELL_PLUGIN_H_

#include <flutter_linux/flutter_linux.h>

G_BEGIN_DECLS

#ifdef FLUTTER_PLUGIN_IMPL
#define FLUTTER_PLUGIN_EXPORT __attribute__((visibility("default")))
#else
#define FLUTTER_PLUGIN_EXPORT
#endif

// Answers the shell's channels: the window's geometry (window_geometry.h)
// and the desktop's fonts (system_fonts.h). The view must already be in its
// window, as it is when the runner registers the plugins.
FLUTTER_PLUGIN_EXPORT void rose_shell_plugin_register_with_registrar(
    FlPluginRegistrar* registrar);

G_END_DECLS

#endif  // ROSE_SHELL_PLUGIN_H_
