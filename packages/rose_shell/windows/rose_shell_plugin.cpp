#include "include/rose_shell/rose_shell_plugin.h"

#include <flutter/plugin_registrar_windows.h>

#include <memory>
#include <utility>

#include "system_fonts.h"
#include "window_geometry.h"

namespace {

// Owned by the registrar, which outlives neither the engine nor its window.
class RoseShellPlugin : public flutter::Plugin {
 public:
  explicit RoseShellPlugin(flutter::PluginRegistrarWindows* registrar)
      : geometry_(registrar) {
    rose_shell::FontsApi::SetUp(registrar->messenger(), &fonts_);
    rose_shell::WindowApi::SetUp(registrar->messenger(), &geometry_);
  }

 private:
  rose_shell::SystemFonts fonts_;
  rose_shell::WindowGeometry geometry_;
};

}  // namespace

void RoseShellPluginRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  auto* windows_registrar =
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar);
  windows_registrar->AddPlugin(
      std::make_unique<RoseShellPlugin>(windows_registrar));
}
