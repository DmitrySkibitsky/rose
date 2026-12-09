import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'shell_database.dart';

/// The main window's size, position and maximized state, kept between
/// sessions in the app's database; the shell's Linux plugin applies and
/// reports them (`packages/rose_shell/linux/window_geometry.cc`). Sizes and positions are in the
/// desktop's window coordinates, not Flutter's logical pixels.
abstract final class WindowGeometry {
  static const _channel = MethodChannel('rose/window');

  /// The settings keys of the runner's fields, which the runner names the
  /// same in both directions.
  static const _ints = {
    'x': 'window_x',
    'y': 'window_y',
    'width': 'window_width',
    'height': 'window_height',
  };
  static const _maximized = 'maximized';
  static const _maximizedKey = 'window_maximized';

  /// Hands the saved geometry to the runner, which applies it before the
  /// first frame shows the window, then saves every change it reports.
  /// Does nothing where no runner answers (a test).
  static Future<void> restore(ShellDatabase db) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'changed') _save(db, call.arguments);
    });
    final saved = <String, Object>{
      for (final MapEntry(key: field, value: key) in _ints.entries)
        field: ?int.tryParse(db.setting(key) ?? ''),
      if (db.setting(_maximizedKey) == 'true') _maximized: true,
    };
    try {
      await _channel.invokeMethod<void>('restore', saved);
    } on MissingPluginException {
      _channel.setMethodCallHandler(null);
    }
  }

  /// The smallest window the apps' layouts are made for, in logical pixels
  /// of the interface at scale 1.
  static const minimumSize = Size(360, 320);

  /// Keeps the window from getting smaller than [minimumSize] at the
  /// interface scale [scale]. Does nothing where no runner answers (a test).
  static Future<void> setMinimumSize(double scale) async {
    final size = minimumSize * scale;
    try {
      await _channel.invokeMethod<void>('setMinimumSize', {
        'width': size.width.ceil(),
        'height': size.height.ceil(),
      });
    } on MissingPluginException {
      return;
    }
  }

  /// Saves what the runner reports; it leaves out the size and position
  /// while the desktop places the window (maximized, tiled), so the last
  /// size of its own is kept to restore.
  static void _save(ShellDatabase db, Object? arguments) {
    if (arguments is! Map) return;
    for (final MapEntry(key: field, value: key) in _ints.entries) {
      if (arguments[field] case final int value) db.setSetting(key, '$value');
    }
    if (arguments[_maximized] case final bool maximized) {
      db.setSetting(_maximizedKey, '$maximized');
    }
  }
}

/// Keeps the window's minimum size in step with the interface [scale].
class WindowMinimumSize extends StatefulWidget {
  const WindowMinimumSize({
    super.key,
    required this.scale,
    required this.child,
  });

  final double scale;
  final Widget child;

  @override
  State<WindowMinimumSize> createState() => _WindowMinimumSizeState();
}

class _WindowMinimumSizeState extends State<WindowMinimumSize> {
  @override
  void initState() {
    super.initState();
    unawaited(WindowGeometry.setMinimumSize(widget.scale));
  }

  @override
  void didUpdateWidget(WindowMinimumSize old) {
    super.didUpdateWidget(old);
    if (old.scale != widget.scale) {
      unawaited(WindowGeometry.setMinimumSize(widget.scale));
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
