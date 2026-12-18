import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'workspace.dart';

/// The ids of the consoles whose text differs from their SQL file's: their
/// tabs say so, and closing one asks first.
final unsavedFilesProvider = NotifierProvider<UnsavedFiles, Set<String>>(
  UnsavedFiles.new,
);

class UnsavedFiles() extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    // A closed tab's changes are gone with it.
    ref.listen(workspaceProvider, (_, workspace) {
      final open = {for (final t in workspace.tabs) t.id};
      if (state.any((id) => !open.contains(id))) {
        state = state.where(open.contains).toSet();
      }
    });
    return const {};
  }

  void mark(String tabId, {required bool unsaved}) {
    if (state.contains(tabId) == unsaved) return;
    state = unsaved ? {...state, tabId} : ({...state}..remove(tabId));
  }
}
