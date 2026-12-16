import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../drivers/ssh/ssh_tunnel.dart' show expandHome;

/// Whether [path] is a single file that a sandbox's portal handed over. The
/// files beside it are out of reach there, SQLite's journal among them: a
/// database in WAL mode does not open, and one written to would lose its
/// journal in a crash.
bool isPortalDocument(String path) =>
    RegExp(r'^/run/(user/\d+|flatpak)/doc/').hasMatch(path);

/// Asks where to save a file; null when the user cancels.
typedef SaveFileChooser = Future<String?> Function({
  required String suggestedName,
  required String label,
  required String extension,
});

/// Asks for a file to read; null when the user cancels.
typedef OpenFileChooser = Future<String?> Function({
  required String label,
  required List<String> extensions,
  required String allFilesLabel,
});

/// The platform's save dialog; widget tests replace it.
final saveFileChooserProvider = Provider<SaveFileChooser>(
  (ref) =>
      ({required suggestedName, required label, required extension}) async =>
          (await getSaveLocation(
            suggestedName: suggestedName,
            acceptedTypeGroups: [
              XTypeGroup(label: label, extensions: [extension]),
            ],
          ))?.path,
);

/// The platform's open dialog; widget tests replace it.
final openFileChooserProvider = Provider<OpenFileChooser>(
  (ref) =>
      ({required label, required extensions, required allFilesLabel}) async =>
          (await openFile(
            acceptedTypeGroups: [
              XTypeGroup(label: label, extensions: extensions),
              XTypeGroup(label: allFilesLabel),
            ],
          ))?.path,
);

/// Asks for a folder; null when the user cancels.
typedef FolderChooser = Future<String?> Function();

/// The platform's folder dialog; widget tests replace it.
final folderChooserProvider = Provider<FolderChooser>(
  (ref) => getDirectoryPath,
);

/// Asks for a private key file; null when the user cancels.
typedef KeyFileChooser = Future<String?> Function();

/// The platform's open dialog in `~/.ssh`, where keys usually are; widget
/// tests replace it.
final keyFileChooserProvider = Provider<KeyFileChooser>(
  (ref) =>
      () async =>
          (await openFile(initialDirectory: expandHome('~/.ssh')))?.path,
);
