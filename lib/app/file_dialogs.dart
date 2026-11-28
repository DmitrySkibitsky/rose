import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
