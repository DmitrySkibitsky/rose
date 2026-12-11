import Cocoa
import FlutterMacOS

/// Answers the shell's questions about the window and the fonts
/// (`pigeons/messages.dart`).
public class RoseShellPlugin: NSObject, FlutterPlugin {
  private let geometry: WindowGeometry

  private init(registrar: FlutterPluginRegistrar) {
    geometry = WindowGeometry(registrar: registrar)
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let plugin = RoseShellPlugin(registrar: registrar)
    WindowApiSetup.setUp(binaryMessenger: registrar.messenger, api: plugin.geometry)
    FontsApiSetup.setUp(binaryMessenger: registrar.messenger, api: SystemFonts())
    // Keeps the plugin as long as the engine.
    registrar.publish(plugin)
  }
}
