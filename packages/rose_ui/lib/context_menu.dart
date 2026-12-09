import 'package:flutter/widgets.dart';

/// Opens the context menu of what has the keyboard, where a secondary click
/// on it would. Widgets with a context menu handle it with an action; the
/// app binds keys to it (Shift+F10 and the Menu key by default).
class ShowContextMenuIntent extends Intent {
  const ShowContextMenuIntent();
}
