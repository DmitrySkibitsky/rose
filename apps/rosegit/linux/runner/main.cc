#include <gtk/gtk.h>

#include <cstdlib>

#include "my_application.h"

int main(int argc, char** argv) {
  // Flutter 3.50 deadlocks on startup under native Wayland: the raster thread
  // holds the renderer lock during a Wayland roundtrip while the GTK main
  // thread waits for that lock in size_allocate, so the window never appears.
  // https://github.com/flutter/flutter/issues/196529 (fix: PR #196945).
  // Use X11 (XWayland) unless GDK_BACKEND is set explicitly; drop this once
  // the fix ships in a stable release.
  if (std::getenv("GDK_BACKEND") == nullptr) {
    gdk_set_allowed_backends("x11,*");
  }

  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
