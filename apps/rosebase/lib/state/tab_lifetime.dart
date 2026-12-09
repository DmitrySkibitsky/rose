import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show KeepAliveLink;

/// Separates a tab's id from the name of one of its panels in the id of
/// the panel's query tab.
const panelSeparator = '/';

/// The workspace tab that [id], a tab's or one of its panels', belongs to.
String ownerTabOf(String id) => id.split(panelSeparator).first;

/// The keep-alive links of the providers each tab owns, by tab id.
///
/// What a tab holds must outlive the widgets that watch it, since a hidden
/// or not yet shown tab watches nothing, and must be let go of with its
/// connections when the tab closes. A provider without auto-dispose
/// cannot do the second: invalidating one that nobody listens to keeps its
/// subscriptions until it is read again. So these providers auto-dispose
/// and keep themselves alive here until [TabLifetimes.release].
final tabLifetimesProvider = Provider<TabLifetimes>((_) => TabLifetimes());

class TabLifetimes() {
  final _links = <String, Set<KeepAliveLink>>{};

  void _keep(String tabId, Ref ref) {
    final link = ref.keepAlive();
    final links = _links[tabId] ??= {};
    links.add(link);
    ref.onDispose(() => links.remove(link));
  }

  /// Lets the providers of tab [tabId] and its panels go once nothing
  /// watches them.
  void release(String tabId) {
    for (final link in _links.remove(tabId) ?? const <KeepAliveLink>{}) {
      link.close();
    }
  }
}

extension TabOwnedRef on Ref {
  /// Keeps this auto-dispose provider until the tab that owns [id] (see
  /// [ownerTabOf]) is released.
  void keepWhileTabOpen(String id) =>
      read(tabLifetimesProvider)._keep(ownerTabOf(id), this);
}
