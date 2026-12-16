import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The column each table tab is asked to show once its rows are there,
/// by tab id: the global search opens a table at one.
final columnRequestProvider =
    NotifierProvider<ColumnRequests, Map<String, String>>(ColumnRequests.new);

class ColumnRequests() extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() => const {};

  void request(String tabId, String column) =>
      state = {...state, tabId: column};

  /// The column asked of [tabId], no longer asked.
  String? take(String tabId) {
    final column = state[tabId];
    if (column != null) state = {...state}..remove(tabId);
    return column;
  }
}

/// What the settings page is asked to search for, from the global search;
/// null once the page has taken it.
final settingsSearchProvider = NotifierProvider<SettingsSearch, String?>(
  SettingsSearch.new,
);

class SettingsSearch() extends Notifier<String?> {
  @override
  String? build() => null;

  void request(String query) => state = query;

  String? take() {
    final query = state;
    state = null;
    return query;
  }
}

/// A data source whose menu the tree is asked to open, and where on the
/// screen (global logical pixels): the tab column's title of the source's
/// tabs asks it, so that both offer the same menu. Null once taken.
final sourceMenuRequestProvider =
    NotifierProvider<
      SourceMenuRequest,
      ({String profileId, double x, double y})?
    >(SourceMenuRequest.new);

class SourceMenuRequest()
    extends Notifier<({String profileId, double x, double y})?> {
  @override
  ({String profileId, double x, double y})? build() => null;

  void request(String profileId, double x, double y) =>
      state = (profileId: profileId, x: x, y: y);

  ({String profileId, double x, double y})? take() {
    final request = state;
    state = null;
    return request;
  }
}
