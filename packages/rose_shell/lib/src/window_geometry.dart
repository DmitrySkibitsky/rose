import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'messages.g.dart';
import 'shell_database.dart';

/// The main window's size, position and maximized state, kept between
/// sessions in the app's database; the shell's plugin applies and reports them
/// (`packages/rose_shell/linux/window_geometry.cc`,
/// `windows/window_geometry.cpp`,
/// `macos/rose_shell/Sources/rose_shell/WindowGeometry.swift`). Sizes and positions are in the
/// desktop's window coordinates, not Flutter's logical pixels.
abstract final class WindowGeometry() {
  static final _api = WindowApi();

  /// The settings keys of the geometry's fields.
  static const _xKey = 'window_x';
  static const _yKey = 'window_y';
  static const _widthKey = 'window_width';
  static const _heightKey = 'window_height';
  static const _maximizedKey = 'window_maximized';

  /// Hands the saved geometry to the runner, which applies it before the
  /// first frame shows the window, then saves every change it reports.
  /// Does nothing where no runner answers (a test).
  static Future<void> restore(ShellDatabase db) async {
    int? saved(String key) => int.tryParse(db.setting(key) ?? '');
    WindowEvents.setUp(_Saver(db));
    try {
      await _api.restore(
        WindowState(
          x: saved(_xKey),
          y: saved(_yKey),
          width: saved(_widthKey),
          height: saved(_heightKey),
          maximized: db.setting(_maximizedKey) == 'true',
        ),
      );
      WindowControls.maximized.value = db.setting(_maximizedKey) == 'true';
    } on PlatformException {
      WindowEvents.setUp(null);
    }
  }

  /// The smallest window an app's layout is made for unless its
  /// `AppSpec.minimumWindowSize` says otherwise, in logical pixels of the
  /// interface at scale 1.
  static const minimumSize = Size(360, 320);

  /// Keeps the window from getting smaller than [minimum] at the interface
  /// scale [scale]. Does nothing where no runner answers (a test).
  static Future<void> setMinimumSize(Size minimum, double scale) async {
    final size = minimum * scale;
    try {
      await _api.setMinimumSize(size.width.ceil(), size.height.ceil());
    } on PlatformException {
      return;
    }
  }
}

/// What the app's own title bar does to the window; nothing where no
/// runner answers (a test).
abstract final class WindowControls() {
  static final _api = WindowApi();

  /// Whether the window is maximized, as the runner last reported.
  static final maximized = ValueNotifier(false);

  /// Whether the desktop's title bar is hidden, so that the app draws its
  /// own; asked before the first frame. On Windows and macOS asking hides
  /// it (`WindowApi.ownTitleBar`).
  static Future<bool> ownTitleBar() async {
    try {
      return await _api.ownTitleBar();
    } on PlatformException {
      return false;
    }
  }

  static void startMove() => _send(_api.startMove);
  static void startResize(WindowEdge edge) =>
      _send(() => _api.startResize(edge));
  static void doubleClickTitleBar() => _send(_api.doubleClickTitleBar);

  /// The app's title bar is [height] high, in the window's points.
  static void setTitleBarHeight(double height) =>
      _send(() => _api.setTitleBarHeight(height));
  static void minimize() => _send(_api.minimize);
  static void toggleMaximize() => _send(_api.toggleMaximize);
  static void close() => _send(_api.close);

  static void _send(Future<void> Function() call) => unawaited(
    call().catchError((Object _) {}, test: (e) => e is PlatformException),
  );
}

/// Saves what the runner reports; it leaves out the size and position
/// while the desktop places the window (maximized, tiled), so the last
/// size of its own is kept to restore.
final class _Saver(final ShellDatabase db) implements WindowEvents {
  @override
  void changed(WindowState state) {
    for (final (key, value) in [
      (WindowGeometry._xKey, state.x),
      (WindowGeometry._yKey, state.y),
      (WindowGeometry._widthKey, state.width),
      (WindowGeometry._heightKey, state.height),
    ]) {
      if (value != null) db.setSetting(key, '$value');
    }
    if (state.maximized case final maximized?) {
      db.setSetting(WindowGeometry._maximizedKey, '$maximized');
      WindowControls.maximized.value = maximized;
    }
  }
}

/// Keeps the window's minimum size, [minimum] at the interface scale 1, in
/// step with the interface [scale].
class const WindowMinimumSize({
  super.key,
  required final Size minimum,
  required final double scale,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<WindowMinimumSize> createState() => _WindowMinimumSizeState();
}

class _WindowMinimumSizeState() extends State<WindowMinimumSize> {
  @override
  void initState() {
    super.initState();
    unawaited(WindowGeometry.setMinimumSize(widget.minimum, widget.scale));
  }

  @override
  void didUpdateWidget(WindowMinimumSize old) {
    super.didUpdateWidget(old);
    if (old.scale != widget.scale || old.minimum != widget.minimum) {
      unawaited(WindowGeometry.setMinimumSize(widget.minimum, widget.scale));
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
