import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Whether the interface follows macOS' keyboard: Command where other
/// desktops have Ctrl, and the modifiers named by their signs.
bool get usesMacKeyboard => defaultTargetPlatform == .macOS;

extension PrimaryModifier on HardwareKeyboard {
  /// The modifier of the platform's commands: Command on macOS, Ctrl
  /// elsewhere.
  bool get isPrimaryPressed =>
      usesMacKeyboard ? isMetaPressed : isControlPressed;
}
