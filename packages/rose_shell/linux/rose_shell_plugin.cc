#include "include/rose_shell/rose_shell_plugin.h"

#include <gtk/gtk.h>

#include "system_fonts.h"
#include "window_geometry.h"

void rose_shell_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  FlView* view = fl_plugin_registrar_get_view(registrar);
  FlBinaryMessenger* messenger = fl_plugin_registrar_get_messenger(registrar);
  system_fonts_register(messenger);
  GtkWidget* window = gtk_widget_get_toplevel(GTK_WIDGET(view));
  if (GTK_IS_WINDOW(window)) {
    window_geometry_register(messenger, GTK_WINDOW(window));
  }
}
