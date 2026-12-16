#include "window_geometry.h"

#include "messages.g.h"

namespace {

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
  RoseShellWindowEvents* events;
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

// Whether the window is maximized, with its position and size while it
// has a size of its own.
void report(Tracker* tracker) {
  if (tracker->window == nullptr) return;
  gboolean maximized = gtk_window_is_maximized(tracker->window);
  int x = 0, y = 0, width = 0, height = 0;
  const bool own = !placed_by_desktop(tracker->window);
  if (own) {
    gtk_window_get_position(tracker->window, &x, &y);
    gtk_window_get_size(tracker->window, &width, &height);
  }
  int64_t x64 = x, y64 = y, width64 = width, height64 = height;
  g_autoptr(RoseShellWindowState) state = rose_shell_window_state_new(
      own ? &x64 : nullptr, own ? &y64 : nullptr, own ? &width64 : nullptr,
      own ? &height64 : nullptr, &maximized);
  rose_shell_window_events_changed(tracker->events, state, nullptr, nullptr,
                                   nullptr);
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

// Maximizing is no step of a drag: the app hears of it at once, so its
// title bar's button shows the new state.
gboolean on_state(GtkWidget*, GdkEventWindowState* event, gpointer data) {
  auto* tracker = static_cast<Tracker*>(data);
  if (!tracker->tracking ||
      !(event->changed_mask & GDK_WINDOW_STATE_MAXIMIZED)) {
    return FALSE;
  }
  if (tracker->timer != 0) g_source_remove(tracker->timer);
  report_now(tracker);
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

// Applied before the window is first shown, so the window opens in place.
RoseShellWindowApiRestoreResponse* handle_restore(RoseShellWindowState* saved,
                                                  gpointer data) {
  auto* tracker = static_cast<Tracker*>(data);
  GtkWindow* window = tracker->window;
  if (window != nullptr) {
    const int64_t* width = rose_shell_window_state_get_width(saved);
    const int64_t* height = rose_shell_window_state_get_height(saved);
    if (width != nullptr && height != nullptr && *width > 0 && *height > 0) {
      gtk_window_resize(window, *width, *height);
      const int64_t* x = rose_shell_window_state_get_x(saved);
      const int64_t* y = rose_shell_window_state_get_y(saved);
      if (x != nullptr && y != nullptr &&
          on_a_monitor(window, {static_cast<int>(*x), static_cast<int>(*y),
                                static_cast<int>(*width),
                                static_cast<int>(*height)})) {
        gtk_window_move(window, *x, *y);
      }
    }
    const gboolean* maximized = rose_shell_window_state_get_maximized(saved);
    if (maximized != nullptr && *maximized) gtk_window_maximize(window);
  }
  tracker->tracking = true;
  return rose_shell_window_api_restore_response_new();
}

// The window cannot be made smaller than this.
RoseShellWindowApiSetMinimumSizeResponse* handle_set_minimum_size(
    int64_t width, int64_t height, gpointer data) {
  auto* tracker = static_cast<Tracker*>(data);
  if (tracker->window != nullptr) {
    GdkGeometry hints = {};
    hints.min_width = width;
    hints.min_height = height;
    gtk_window_set_geometry_hints(tracker->window, nullptr, &hints,
                                  GDK_HINT_MIN_SIZE);
  }
  return rose_shell_window_api_set_minimum_size_response_new();
}

// The runner hides the desktop's title bar by giving the window a header
// bar it never shows: GTK keeps drawing the frame (shadow, resize edges).
RoseShellWindowApiOwnTitleBarResponse* handle_own_title_bar(gpointer data) {
  auto* tracker = static_cast<Tracker*>(data);
  GtkWidget* title_bar = tracker->window == nullptr
                             ? nullptr
                             : gtk_window_get_titlebar(tracker->window);
  return rose_shell_window_api_own_title_bar_response_new(
      title_bar != nullptr && !gtk_widget_get_visible(title_bar));
}

// The window manager takes the pointer for the move, so the view would
// never see its button go up: it is told so first, where the pointer is.
void release_pointer(GdkDevice* pointer, guint32 time) {
  int x = 0, y = 0;
  GdkWindow* under = gdk_device_get_window_at_position(pointer, &x, &y);
  if (under == nullptr) return;
  int root_x = 0, root_y = 0;
  gdk_device_get_position(pointer, nullptr, &root_x, &root_y);
  GdkEvent* event = gdk_event_new(GDK_BUTTON_RELEASE);
  event->button.window = GDK_WINDOW(g_object_ref(under));
  event->button.send_event = TRUE;
  event->button.time = time;
  event->button.x = x;
  event->button.y = y;
  event->button.x_root = root_x;
  event->button.y_root = root_y;
  event->button.button = GDK_BUTTON_PRIMARY;
  gdk_event_set_device(event, pointer);
  gtk_main_do_event(event);
  gdk_event_free(event);
}

RoseShellWindowApiStartMoveResponse* handle_start_move(gpointer data) {
  auto* tracker = static_cast<Tracker*>(data);
  GtkWindow* window = tracker->window;
  if (window != nullptr) {
    GdkSeat* seat =
        gdk_display_get_default_seat(gtk_widget_get_display(GTK_WIDGET(window)));
    GdkDevice* pointer = gdk_seat_get_pointer(seat);
    const guint32 time = gtk_get_current_event_time();
    release_pointer(pointer, time);
    int x = 0, y = 0;
    gdk_device_get_position(pointer, nullptr, &x, &y);
    gtk_window_begin_move_drag(window, GDK_BUTTON_PRIMARY, x, y, time);
  }
  return rose_shell_window_api_start_move_response_new();
}

// GTK keeps the frame's edges that resize the window: the title bar covers
// none of them.
RoseShellWindowApiStartResizeResponse* handle_start_resize(
    RoseShellWindowEdge edge, gpointer data) {
  return rose_shell_window_api_start_resize_response_new();
}

void toggle_maximize(GtkWindow* window) {
  if (window == nullptr) return;
  if (gtk_window_is_maximized(window)) {
    gtk_window_unmaximize(window);
  } else {
    gtk_window_maximize(window);
  }
}

RoseShellWindowApiDoubleClickTitleBarResponse* handle_double_click_title_bar(
    gpointer data) {
  toggle_maximize(static_cast<Tracker*>(data)->window);
  return rose_shell_window_api_double_click_title_bar_response_new();
}

// The app draws the window's buttons itself.
RoseShellWindowApiSetTitleBarHeightResponse* handle_set_title_bar_height(
    double height, gpointer data) {
  return rose_shell_window_api_set_title_bar_height_response_new();
}

RoseShellWindowApiMinimizeResponse* handle_minimize(gpointer data) {
  auto* tracker = static_cast<Tracker*>(data);
  if (tracker->window != nullptr) gtk_window_iconify(tracker->window);
  return rose_shell_window_api_minimize_response_new();
}

RoseShellWindowApiToggleMaximizeResponse* handle_toggle_maximize(
    gpointer data) {
  toggle_maximize(static_cast<Tracker*>(data)->window);
  return rose_shell_window_api_toggle_maximize_response_new();
}

RoseShellWindowApiCloseResponse* handle_close(gpointer data) {
  auto* tracker = static_cast<Tracker*>(data);
  if (tracker->window != nullptr) gtk_window_close(tracker->window);
  return rose_shell_window_api_close_response_new();
}

constexpr RoseShellWindowApiVTable kWindowApi = {
    .restore = handle_restore,
    .set_minimum_size = handle_set_minimum_size,
    .own_title_bar = handle_own_title_bar,
    .start_move = handle_start_move,
    .start_resize = handle_start_resize,
    .double_click_title_bar = handle_double_click_title_bar,
    .set_title_bar_height = handle_set_title_bar_height,
    .minimize = handle_minimize,
    .toggle_maximize = handle_toggle_maximize,
    .close = handle_close,
};

void free_tracker(gpointer data) {
  auto* tracker = static_cast<Tracker*>(data);
  if (tracker->timer != 0) g_source_remove(tracker->timer);
  if (tracker->window != nullptr) {
    g_signal_handlers_disconnect_by_data(tracker->window, tracker);
    g_object_remove_weak_pointer(G_OBJECT(tracker->window),
                                 reinterpret_cast<gpointer*>(&tracker->window));
  }
  g_clear_object(&tracker->events);
  g_free(tracker);
}

}  // namespace

void window_geometry_register(FlBinaryMessenger* messenger,
                              GtkWindow* window) {
  auto* tracker = g_new0(Tracker, 1);
  tracker->window = window;
  tracker->events = rose_shell_window_events_new(messenger, nullptr);
  g_object_add_weak_pointer(G_OBJECT(window),
                            reinterpret_cast<gpointer*>(&tracker->window));
  g_signal_connect(window, "configure-event", G_CALLBACK(on_change), tracker);
  g_signal_connect(window, "window-state-event", G_CALLBACK(on_change),
                   tracker);
  g_signal_connect_after(window, "window-state-event", G_CALLBACK(on_state),
                         tracker);
  g_signal_connect(window, "delete-event", G_CALLBACK(on_delete), tracker);
  rose_shell_window_api_set_method_handlers(messenger, nullptr, &kWindowApi,
                                            tracker, free_tracker);
}
