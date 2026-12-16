#ifndef ROSE_SHELL_WINDOW_GEOMETRY_H_
#define ROSE_SHELL_WINDOW_GEOMETRY_H_

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

// Answers the shell's WindowApi for [window]: applies the size, position
// and maximized state the app saved, keeps the window from getting smaller
// than the app asks, and moves, minimizes, maximizes and closes it for the
// app's own title bar. Reports every change of the geometry through
// WindowEvents (pigeons/messages.dart).
void window_geometry_register(FlBinaryMessenger* messenger, GtkWindow* window);

#endif  // ROSE_SHELL_WINDOW_GEOMETRY_H_
