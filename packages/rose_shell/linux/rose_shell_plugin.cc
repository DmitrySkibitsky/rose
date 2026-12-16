#include "include/rose_shell/rose_shell_plugin.h"

#include <gtk/gtk.h>

#include "system_fonts.h"
#include "window_geometry.h"

// Without a compositor GTK frames a window that draws its own title bar
// with a solid border to resize it by ("solid-csd"), in the desktop
// theme's colours; the app's bars meet the window's edges instead, and the
// window manager resizes it. With a compositor the frame is a shadow and
// stays.
static void drop_solid_frame() {
  GtkCssProvider* css = gtk_css_provider_new();
  gtk_css_provider_load_from_data(
      css,
      ".solid-csd decoration { padding: 0; border-width: 0; box-shadow: none; }",
      -1, nullptr);
  gtk_style_context_add_provider_for_screen(
      gdk_screen_get_default(), GTK_STYLE_PROVIDER(css),
      GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);
  g_object_unref(css);
}

void rose_shell_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  FlView* view = fl_plugin_registrar_get_view(registrar);
  FlBinaryMessenger* messenger = fl_plugin_registrar_get_messenger(registrar);
  system_fonts_register(messenger);
  GtkWidget* window = gtk_widget_get_toplevel(GTK_WIDGET(view));
  if (GTK_IS_WINDOW(window)) {
    window_geometry_register(messenger, GTK_WINDOW(window));
    drop_solid_frame();
  }
}
