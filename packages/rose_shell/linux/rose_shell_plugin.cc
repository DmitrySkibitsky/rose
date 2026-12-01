#include "include/rose_shell/rose_shell_plugin.h"

#include <gtk/gtk.h>

#include "system_fonts.h"
#include "window_geometry.h"

void rose_shell_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  FlView* view = fl_plugin_registrar_get_view(registrar);
  FlBinaryMessenger* messenger = fl_plugin_registrar_get_messenger(registrar);
  // The channels live as long as the view that answers through them.
  g_object_set_data_full(G_OBJECT(view), "rose-shell-system-fonts",
                         system_fonts_channel_new(messenger), g_object_unref);
  GtkWidget* window = gtk_widget_get_toplevel(GTK_WIDGET(view));
  if (GTK_IS_WINDOW(window)) {
    g_object_set_data_full(
        G_OBJECT(view), "rose-shell-window-geometry",
        window_geometry_channel_new(messenger, GTK_WINDOW(window)),
        g_object_unref);
  }
}
