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
  // The desktop draws the title bar: the runner keeps the standard frame.
  ErrorOr<bool> OwnTitleBar() override;
  std::optional<FlutterError> StartMove() override;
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
};

}  // namespace rose_shell

#endif  // ROSE_SHELL_WINDOW_GEOMETRY_H_
