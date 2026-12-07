import 'package:material_ui/material_ui.dart';

import 'alert.dart';
import 'gliding_scroll.dart';
import 'ui_strings.dart';

/// Asks before something that cannot be undone, and stays while it runs.
/// Shown with `showDialog`; whoever shows it closes it once [onConfirm] is
/// done.
///
/// Cancel has the keyboard: Enter pressed out of habit must not delete
/// anything.
class ConfirmDialog extends StatelessWidget {
  const ConfirmDialog({
    super.key,
    required this.title,
    required this.warning,
    required this.confirmLabel,
    required this.onConfirm,
    this.content,
    this.running = false,
    this.onStop,
    this.error,
  });

  /// The question, naming what is affected.
  final String title;

  /// What is lost.
  final String warning;

  /// The action's own verb, not "OK".
  final String confirmLabel;
  final VoidCallback onConfirm;

  /// Under the warning, such as what exactly runs, or options.
  final Widget? content;

  /// [onConfirm] is at work: the dialog cannot be closed, which would leave
  /// it running out of sight, and Cancel calls [onStop].
  final bool running;

  /// Null when the work cannot be stopped.
  final VoidCallback? onStop;

  /// Why the last attempt failed, in the words of what failed.
  final String? error;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !running,
      child: AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 480,
          child: GlidingScroll(
            builder: (context, scroll) => SingleChildScrollView(
              controller: scroll,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Alert(kind: AlertKind.warning, message: warning),
                  if (content case final content?) ...[
                    const SizedBox(height: 12),
                    content,
                  ],
                  if (error case final error?) ...[
                    const SizedBox(height: 12),
                    Alert(kind: AlertKind.error, message: error, code: true),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          if (running)
            const SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          TextButton(
            autofocus: true,
            onPressed: running ? onStop : () => Navigator.of(context).pop(),
            child: Text(context.uiStrings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: running ? null : onConfirm,
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }
}
