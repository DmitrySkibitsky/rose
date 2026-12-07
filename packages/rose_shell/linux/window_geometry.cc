#include "window_geometry.h"

namespace {

constexpr char kChannel[] = "rose/window";

// A drag or a resize sends a configure event per step; the app hears of
// the geometry once it has rested this long.
constexpr guint kReportDelayMs = 300;

// A saved position is used only when this much of the window falls on a
// monitor's work area, so a window saved on a monitor that is gone does
// not open out of reach.
constexpr int kMinVisibleWidth = 100;
constexpr int kMinVisibleHeight = 50;

struct Tracker {
  GtkWindow* window;  // A weak pointer: null once the window is destroyed.
  FlMethodChannel* channel;
  guint timer;
  // Changes are reported only after the saved geometry was applied, so
  // the default size of the start-up is never saved over it.
  bool tracking;
};

// The window takes part of the screen the desktop chose (maximized, tiled
// to an edge or full screen): its size then is not the one to restore.
bool placed_by_desktop(GtkWindow* window) {
  GdkWindow* gdk_window = gtk_widget_get_window(GTK_WIDGET(window));
  if (gdk_window == nullptr) return false;
  return gdk_window_get_state(gdk_window) &
         (GDK_WINDOW_STATE_MAXIMIZED | GDK_WINDOW_STATE_FULLSCREEN |
          GDK_WINDOW_STATE_TILED);
}

// {"maximized": bool}, with "x", "y", "width" and "height" while the window
// has a size of its own.
void report(Tracker* tracker) {
  if (tracker->window == nullptr) return;
  FlValue* args = fl_value_new_map();
  fl_value_set_string_take(
      args, "maximized",
      fl_value_new_bool(gtk_window_is_maximized(tracker->window)));
  if (!placed_by_desktop(tracker->window)) {
    int x, y, width, height;
    gtk_window_get_position(tracker->window, &x, &y);
    gtk_window_get_size(tracker->window, &width, &height);
    fl_value_set_string_take(args, "x", fl_value_new_int(x));
    fl_value_set_string_take(args, "y", fl_value_new_int(y));
    fl_value_set_string_take(args, "width", fl_value_new_int(width));
    fl_value_set_string_take(args, "height", fl_value_new_int(height));
  }
  fl_method_channel_invoke_method(tracker->channel, "changed", args, nullptr,
                                  nullptr, nullptr);
  fl_value_unref(args);
}

gboolean report_now(gpointer data) {
  auto* tracker = static_cast<Tracker*>(data);
  tracker->timer = 0;
  report(tracker);
  return G_SOURCE_REMOVE;
}

// The window reads its new geometry only after its own handler of the
// event, so it is read from the timer, not here.
gboolean on_change(GtkWidget*, GdkEvent*, gpointer data) {
  auto* tracker = static_cast<Tracker*>(data);
  if (!tracker->tracking) return FALSE;
  if (tracker->timer != 0) g_source_remove(tracker->timer);
  tracker->timer = g_timeout_add(kReportDelayMs, report_now, tracker);
  return FALSE;
}

// A change made just before closing still reaches the app.
gboolean on_delete(GtkWidget*, GdkEvent*, gpointer data) {
  auto* tracker = static_cast<Tracker*>(data);
  if (tracker->timer != 0) {
    g_source_remove(tracker->timer);
    report_now(tracker);
  }
  return FALSE;
}

bool on_a_monitor(GtkWindow* window, const GdkRectangle& rect) {
  GdkDisplay* display = gtk_widget_get_display(GTK_WIDGET(window));
  for (int i = 0; i < gdk_display_get_n_monitors(display); i++) {
    GdkRectangle area, overlap;
    gdk_monitor_get_workarea(gdk_display_get_monitor(display, i), &area);
    if (gdk_rectangle_intersect(&rect, &area, &overlap) &&
        overlap.width >= kMinVisibleWidth &&
        overlap.height >= kMinVisibleHeight) {
      return true;
    }
  }
  return false;
}

// An int field of [args], or false when it is missing.
bool int_arg(FlValue* args, const char* key, int* value) {
  FlValue* field = fl_value_lookup_string(args, key);
  if (field == nullptr || fl_value_get_type(field) != FL_VALUE_TYPE_INT) {
    return false;
  }
  *value = static_cast<int>(fl_value_get_int(field));
  return true;
}

// Takes {"x"?, "y"?, "width"?, "height"?, "maximized"?}; applied before the
// window is first shown, so the window opens in place.
void restore(Tracker* tracker, FlValue* args) {
  GtkWindow* window = tracker->window;
  if (window != nullptr && fl_value_get_type(args) == FL_VALUE_TYPE_MAP) {
    int width, height, x, y;
    if (int_arg(args, "width", &width) && int_arg(args, "height", &height) &&
        width > 0 && height > 0) {
      gtk_window_resize(window, width, height);
      if (int_arg(args, "x", &x) && int_arg(args, "y", &y) &&
          on_a_monitor(window, {x, y, width, height})) {
        gtk_window_move(window, x, y);
      }
    }
    FlValue* maximized = fl_value_lookup_string(args, "maximized");
    if (maximized != nullptr &&
        fl_value_get_type(maximized) == FL_VALUE_TYPE_BOOL &&
        fl_value_get_bool(maximized)) {
      gtk_window_maximize(window);
    }
  }
  tracker->tracking = true;
}

// Takes {"width", "height"}: the window cannot be made smaller.
void set_minimum_size(Tracker* tracker, FlValue* args) {
  int width, height;
  if (tracker->window == nullptr ||
      fl_value_get_type(args) != FL_VALUE_TYPE_MAP ||
      !int_arg(args, "width", &width) || !int_arg(args, "height", &height)) {
    return;
  }
  GdkGeometry hints = {};
  hints.min_width = width;
  hints.min_height = height;
  gtk_window_set_geometry_hints(tracker->window, nullptr, &hints,
                                GDK_HINT_MIN_SIZE);
}

void handle(FlMethodChannel*, FlMethodCall* call, gpointer data) {
  auto* tracker = static_cast<Tracker*>(data);
  const gchar* method = fl_method_call_get_name(call);
  g_autoptr(FlMethodResponse) response = nullptr;
  if (g_strcmp0(method, "restore") == 0) {
    restore(tracker, fl_method_call_get_args(call));
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (g_strcmp0(method, "setMinimumSize") == 0) {
    set_minimum_size(tracker, fl_method_call_get_args(call));
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }
  g_autoptr(GError) error = nullptr;
  if (!fl_method_call_respond(call, response, &error)) {
    g_warning("Failed to answer %s: %s", method, error->message);
  }
}

void free_tracker(gpointer data) {
  auto* tracker = static_cast<Tracker*>(data);
  if (tracker->timer != 0) g_source_remove(tracker->timer);
  if (tracker->window != nullptr) {
    g_signal_handlers_disconnect_by_data(tracker->window, tracker);
    g_object_remove_weak_pointer(G_OBJECT(tracker->window),
                                 reinterpret_cast<gpointer*>(&tracker->window));
  }
  g_free(tracker);
}

}  // namespace

FlMethodChannel* window_geometry_channel_new(FlBinaryMessenger* messenger,
                                             GtkWindow* window) {
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  FlMethodChannel* channel =
      fl_method_channel_new(messenger, kChannel, FL_METHOD_CODEC(codec));
  auto* tracker = g_new0(Tracker, 1);
  tracker->window = window;
  tracker->channel = channel;
  g_object_add_weak_pointer(G_OBJECT(window),
                            reinterpret_cast<gpointer*>(&tracker->window));
  g_signal_connect(window, "configure-event", G_CALLBACK(on_change), tracker);
  g_signal_connect(window, "window-state-event", G_CALLBACK(on_change),
                   tracker);
  g_signal_connect(window, "delete-event", G_CALLBACK(on_delete), tracker);
  fl_method_channel_set_method_call_handler(channel, handle, tracker,
                                            free_tracker);
  return channel;
}
