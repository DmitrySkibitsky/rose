#ifndef ROSE_SHELL_WINDOW_GEOMETRY_H_
#define ROSE_SHELL_WINDOW_GEOMETRY_H_

#include <windows.h>

#include <flutter/plugin_registrar_windows.h>

#include <optional>

#include "messages.g.h"

namespace rose_shell {

// Applies the saved size, position and maximized state before the runner
// shows the window, then reports their changes.
//
// Sizes and positions are GetWindowPlacement's: physical pixels of the
// window while it is neither maximized nor minimized.
class WindowGeometry : public WindowApi {
 public:
  explicit WindowGeometry(flutter::PluginRegistrarWindows* registrar);
  ~WindowGeometry() override;

  std::optional<FlutterError> Restore(const WindowState& saved) override;
  std::optional<FlutterError> SetMinimumSize(int64_t width,
                                             int64_t height) override;
  // Hides the desktop's title bar and answers true: the app draws its own.
  // The window keeps its frame on the other sides (shadow, snapping, the
  // edges that resize it); the app's title bar takes the top edge's resizing
  // over (StartResize).
  ErrorOr<bool> OwnTitleBar() override;
  std::optional<FlutterError> StartMove() override;
  std::optional<FlutterError> StartResize(const WindowEdge& edge) override;
  std::optional<FlutterError> DoubleClickTitleBar() override;
  std::optional<FlutterError> SetTitleBarHeight(double height) override;
  std::optional<FlutterError> Minimize() override;
  std::optional<FlutterError> ToggleMaximize() override;
  std::optional<FlutterError> Close() override;

 private:
  std::optional<LRESULT> HandleMessage(HWND window, UINT message,
                                       WPARAM wparam, LPARAM lparam);
  HWND Window() const;
  void Report(HWND window);

  flutter::PluginRegistrarWindows* registrar_;
  WindowEvents events_;
  int delegate_;
  // Changes are reported only after the saved geometry was applied, so the
  // default size of the start-up is never saved over it.
  bool tracking_ = false;
  bool report_waits_ = false;
  // In logical pixels, without the frame; zero is no limit.
  int min_width_ = 0;
  int min_height_ = 0;
  // The client area reaches the window's top: there is no caption.
  bool own_title_bar_ = false;
};

}  // namespace rose_shell

#endif  // ROSE_SHELL_WINDOW_GEOMETRY_H_
