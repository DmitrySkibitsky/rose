#ifndef ROSE_SHELL_WINDOW_GEOMETRY_H_
#define ROSE_SHELL_WINDOW_GEOMETRY_H_

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

// Answers the `rose/window` channel: applies the size, position and
// maximized state the app saved, then reports every change of them, and
// keeps the window from getting smaller than the app asks. The
// returned channel must stay referenced while the view lives.
// Answers the shell's WindowApi for [window] and reports its changes
// through WindowEvents (pigeons/messages.dart).
void window_geometry_register(FlBinaryMessenger* messenger, GtkWindow* window);

#endif  // ROSE_SHELL_WINDOW_GEOMETRY_H_
