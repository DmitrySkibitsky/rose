import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rose_shell/rose_shell.dart';

/// The text of the app's log: the file before the current one, then the
/// current one. Empty without a log.
final logTextProvider = FutureProvider.autoDispose<String>((ref) async {
  final files = ref.watch(appLogProvider)?.files ?? const [];
  final texts = [
    for (final file in files.take(2).toList().reversed)
      await file.readAsString(),
  ];
  return texts.join();
});
