// What the shell asks of its platform plugin and what the plugin reports.
// Regenerate with `make pigeon` after a change.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    gobjectHeaderOut: 'linux/messages.g.h',
    gobjectSourceOut: 'linux/messages.g.cc',
    gobjectOptions: GObjectOptions(module: 'RoseShell'),
    cppHeaderOut: 'windows/messages.g.h',
    cppSourceOut: 'windows/messages.g.cpp',
    cppOptions: CppOptions(namespace: 'rose_shell'),
    swiftOut: 'macos/rose_shell/Sources/rose_shell/messages.g.swift',
    dartPackageName: 'rose_shell',
  ),
)
/// A window's size, position and maximized state, in the desktop's window
/// coordinates; a field the desktop decides (tiled, maximized) is null.
class WindowState {
  int? x;
  int? y;
  int? width;
  int? height;
  bool? maximized;
}

/// The desktop's font families; null where it names none. Not `interface`:
/// Windows' headers define that word as a macro.
class DesktopFonts {
  String? interfaceFont;
  String? monospaceFont;
}

class FontFamilyInfo {
  FontFamilyInfo({required this.name, required this.monospace});

  String name;

  /// Every character is as wide as the others.
  bool monospace;
}

/// An edge of the window that the app's title bar covers, where it lets the
/// pointer resize the window.
enum WindowEdge { top, topLeft, topRight }

@HostApi()
abstract class WindowApi {
  /// Applies [saved] before the first frame shows the window, then reports
  /// every change through [WindowEvents].
  void restore(WindowState saved);

  /// The window cannot be made smaller than this.
  void setMinimumSize(int width, int height);

  /// Whether the app draws the window's title bar: the desktop's is hidden.
  /// On Windows and macOS asking hides it; on Linux the runner did.
  bool ownTitleBar();

  /// Lets the desktop move the window with the pointer, whose button is
  /// down on the app's title bar.
  void startMove();

  /// Lets the desktop resize the window from [edge] with the pointer, whose
  /// button is down where the app's title bar covers that edge (Windows).
  void startResize(WindowEdge edge);

  /// Does what a double click on a title bar does on the desktop: maximizes
  /// the window or gives it back its size; on macOS, what the system
  /// settings say (zoom, minimize or nothing).
  void doubleClickTitleBar();

  /// The app's title bar is [height] high, in the window's points: the
  /// desktop's window buttons are centred in it (macOS).
  void setTitleBarHeight(double height);

  void minimize();

  /// Maximizes the window, or gives it back its own size.
  void toggleMaximize();

  /// Asks the window to close, as the desktop's close button does.
  void close();
}

@FlutterApi()
abstract class WindowEvents {
  void changed(WindowState state);
}

@HostApi()
abstract class FontsApi {
  DesktopFonts defaults();

  List<FontFamilyInfo> families();
}
