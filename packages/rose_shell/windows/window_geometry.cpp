#include "window_geometry.h"

namespace rose_shell {

namespace {

// A drag or a resize sends a message per step; the app hears of the geometry
// once it has rested this long.
constexpr UINT kReportDelayMs = 300;

// Any value the runner and other plugins are unlikely to use for a timer.
constexpr UINT_PTR kReportTimer = 0x726f7365;

// Set on a window to be shown maximized: the runner reads it when it shows
// the window with the first frame (Win32Window::Show).
constexpr wchar_t kMaximizeProperty[] = L"RoseShellMaximize";

// How far a maximized window reaches past its monitor on every side: the
// frame Windows keeps outside the screen.
int MaximizedOverhang(HWND window) {
  const UINT dpi = GetDpiForWindow(window);
  return GetSystemMetricsForDpi(SM_CYFRAME, dpi) +
         GetSystemMetricsForDpi(SM_CXPADDEDBORDER, dpi);
}

bool Place(HWND window, const RECT& rect) {
  WINDOWPLACEMENT placement = {};
  placement.length = sizeof(placement);
  if (!GetWindowPlacement(window, &placement)) return false;
  placement.showCmd = IsWindowVisible(window) ? SW_SHOWNORMAL : SW_HIDE;
  placement.rcNormalPosition = rect;
  // Windows moves a window that would open outside every monitor into view.
  return SetWindowPlacement(window, &placement);
}

}  // namespace

WindowGeometry::WindowGeometry(flutter::PluginRegistrarWindows* registrar)
    : registrar_(registrar), events_(registrar->messenger()) {
  delegate_ = registrar_->RegisterTopLevelWindowProcDelegate(
      [this](HWND window, UINT message, WPARAM wparam, LPARAM lparam) {
        return HandleMessage(window, message, wparam, lparam);
      });
}

WindowGeometry::~WindowGeometry() {
  registrar_->UnregisterTopLevelWindowProcDelegate(delegate_);
}

// The runner puts the view into its window only after registering the
// plugins, so the window is looked up when it is needed.
HWND WindowGeometry::Window() const {
  flutter::FlutterView* view = registrar_->GetView();
  if (view == nullptr) return nullptr;
  return GetAncestor(view->GetNativeWindow(), GA_ROOT);
}

std::optional<FlutterError> WindowGeometry::Restore(const WindowState& saved) {
  HWND window = Window();
  if (window != nullptr) {
    const int64_t* x = saved.x();
    const int64_t* y = saved.y();
    const int64_t* width = saved.width();
    const int64_t* height = saved.height();
    if (x != nullptr && y != nullptr && width != nullptr &&
        height != nullptr && *width > 0 && *height > 0) {
      const RECT rect = {static_cast<LONG>(*x), static_cast<LONG>(*y),
                         static_cast<LONG>(*x + *width),
                         static_cast<LONG>(*y + *height)};
      const UINT dpi = GetDpiForWindow(window);
      // Moved to a monitor of another scale, the window is resized for it
      // (WM_DPICHANGED); the saved size was already of that monitor.
      if (Place(window, rect) && GetDpiForWindow(window) != dpi) {
        Place(window, rect);
      }
    }
    if (saved.maximized() != nullptr && *saved.maximized()) {
      SetPropW(window, kMaximizeProperty, reinterpret_cast<HANDLE>(1));
    }
  }
  tracking_ = true;
  return std::nullopt;
}

std::optional<FlutterError> WindowGeometry::SetMinimumSize(int64_t width,
                                                           int64_t height) {
  min_width_ = static_cast<int>(width);
  min_height_ = static_cast<int>(height);
  // Windows asks for the smallest size (WM_GETMINMAXINFO) only when the
  // window is sized: one restored smaller is given its own size again.
  HWND window = Window();
  RECT rect = {};
  if (window != nullptr && !IsZoomed(window) && !IsIconic(window) &&
      GetWindowRect(window, &rect)) {
    SetWindowPos(window, nullptr, 0, 0, rect.right - rect.left,
                 rect.bottom - rect.top,
                 SWP_NOMOVE | SWP_NOZORDER | SWP_NOACTIVATE);
  }
  return std::nullopt;
}

ErrorOr<bool> WindowGeometry::OwnTitleBar() {
  HWND window = Window();
  if (window == nullptr) return false;
  own_title_bar_ = true;
  // The frame is measured again (WM_NCCALCSIZE), now without the caption.
  SetWindowPos(window, nullptr, 0, 0, 0, 0,
               SWP_FRAMECHANGED | SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER |
                   SWP_NOACTIVATE);
  return true;
}

std::optional<FlutterError> WindowGeometry::StartMove() {
  HWND window = Window();
  if (window != nullptr) {
    // The pointer is held by the view; the move takes it as a press on the
    // caption would.
    ReleaseCapture();
    SendMessageW(window, WM_NCLBUTTONDOWN, HTCAPTION, 0);
  }
  return std::nullopt;
}

std::optional<FlutterError> WindowGeometry::StartResize(
    const WindowEdge& edge) {
  HWND window = Window();
  if (window == nullptr || IsZoomed(window)) return std::nullopt;
  WPARAM hit = HTTOP;
  switch (edge) {
    case WindowEdge::kTop:
      hit = HTTOP;
      break;
    case WindowEdge::kTopLeft:
      hit = HTTOPLEFT;
      break;
    case WindowEdge::kTopRight:
      hit = HTTOPRIGHT;
      break;
  }
  // As StartMove: a press on that edge of the frame.
  ReleaseCapture();
  SendMessageW(window, WM_NCLBUTTONDOWN, hit, 0);
  return std::nullopt;
}

std::optional<FlutterError> WindowGeometry::DoubleClickTitleBar() {
  return ToggleMaximize();
}

// The app draws the window's buttons itself.
std::optional<FlutterError> WindowGeometry::SetTitleBarHeight(double height) {
  return std::nullopt;
}

std::optional<FlutterError> WindowGeometry::Minimize() {
  if (HWND window = Window()) ShowWindow(window, SW_MINIMIZE);
  return std::nullopt;
}

std::optional<FlutterError> WindowGeometry::ToggleMaximize() {
  if (HWND window = Window()) {
    ShowWindow(window, IsZoomed(window) ? SW_RESTORE : SW_MAXIMIZE);
  }
  return std::nullopt;
}

std::optional<FlutterError> WindowGeometry::Close() {
  if (HWND window = Window()) PostMessageW(window, WM_CLOSE, 0, 0);
  return std::nullopt;
}

void WindowGeometry::Report(HWND window) {
  WINDOWPLACEMENT placement = {};
  placement.length = sizeof(placement);
  if (!GetWindowPlacement(window, &placement)) return;
  const RECT& rect = placement.rcNormalPosition;
  WindowState state;
  state.set_x(static_cast<int64_t>(rect.left));
  state.set_y(static_cast<int64_t>(rect.top));
  state.set_width(static_cast<int64_t>(rect.right - rect.left));
  state.set_height(static_cast<int64_t>(rect.bottom - rect.top));
  state.set_maximized(placement.showCmd == SW_SHOWMAXIMIZED ||
                      (placement.showCmd == SW_SHOWMINIMIZED &&
                       (placement.flags & WPF_RESTORETOMAXIMIZED) != 0));
  events_.Changed(state, [] {}, [](const FlutterError&) {});
}

std::optional<LRESULT> WindowGeometry::HandleMessage(HWND window, UINT message,
                                                     WPARAM wparam,
                                                     LPARAM lparam) {
  switch (message) {
    case WM_GETMINMAXINFO: {
      if (min_width_ == 0 || min_height_ == 0) return std::nullopt;
      const UINT dpi = GetDpiForWindow(window);
      RECT rect = {0, 0, MulDiv(min_width_, dpi, USER_DEFAULT_SCREEN_DPI),
                   MulDiv(min_height_, dpi, USER_DEFAULT_SCREEN_DPI)};
      AdjustWindowRectExForDpi(
          &rect, static_cast<DWORD>(GetWindowLongPtr(window, GWL_STYLE)),
          FALSE, static_cast<DWORD>(GetWindowLongPtr(window, GWL_EXSTYLE)),
          dpi);
      // Without a caption the frame adds nothing over the client area.
      if (own_title_bar_) rect.top = 0;
      auto* info = reinterpret_cast<MINMAXINFO*>(lparam);
      info->ptMinTrackSize = {rect.right - rect.left, rect.bottom - rect.top};
      return 0;
    }
    // The client area keeps the frame's sides and bottom, and reaches up to
    // the window's top: the caption is the app's own title bar.
    case WM_NCCALCSIZE: {
      if (!own_title_bar_ || wparam == FALSE) return std::nullopt;
      auto* params = reinterpret_cast<NCCALCSIZE_PARAMS*>(lparam);
      const LONG top = params->rgrc[0].top;
      DefWindowProcW(window, message, wparam, lparam);
      params->rgrc[0].top = top;
      // Maximized, the window reaches past the monitor's top as past its
      // other sides, which DefWindowProc already took off.
      if (IsZoomed(window)) params->rgrc[0].top += MaximizedOverhang(window);
      return 0;
    }
    // Moved, resized, maximized or restored.
    case WM_WINDOWPOSCHANGED:
      // The runner's first show comes through here as well: what it shows is
      // what was saved.
      if (tracking_ && IsWindowVisible(window)) {
        report_waits_ = SetTimer(window, kReportTimer, kReportDelayMs,
                                 nullptr) != 0;
      }
      return std::nullopt;
    case WM_TIMER:
      if (wparam != kReportTimer) return std::nullopt;
      KillTimer(window, kReportTimer);
      report_waits_ = false;
      Report(window);
      return 0;
    // A change made just before closing still reaches the app.
    case WM_CLOSE:
      if (report_waits_) {
        KillTimer(window, kReportTimer);
        report_waits_ = false;
        Report(window);
      }
      return std::nullopt;
    case WM_NCDESTROY:
      RemovePropW(window, kMaximizeProperty);
      return std::nullopt;
  }
  return std::nullopt;
}

}  // namespace rose_shell
