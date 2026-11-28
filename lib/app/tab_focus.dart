import 'package:material_ui/material_ui.dart';

/// What a tab's content needs to know about the tab list above it.
///
/// The list keeps the keyboard while it switches tabs, so the content must
/// not take the focus when its tab comes to the front then; Enter in the
/// list asks the active content to take it ([contentFocusRequests]).
class TabFocusScope extends InheritedWidget {
  const TabFocusScope({
    super.key,
    required this.listFocus,
    required this.contentFocusRequests,
    required super.child,
  });

  /// The tab list's focus.
  final FocusNode listFocus;

  /// Grows each time the active tab's content should take the keyboard.
  final ValueNotifier<int> contentFocusRequests;

  /// Read without a dependency: both fields live as long as the list.
  static TabFocusScope? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<TabFocusScope>();

  @override
  bool updateShouldNotify(TabFocusScope old) =>
      old.listFocus != listFocus ||
      old.contentFocusRequests != contentFocusRequests;
}
