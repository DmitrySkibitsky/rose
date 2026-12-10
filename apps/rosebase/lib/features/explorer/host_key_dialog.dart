import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../l10n/l10n.dart';
import '../../state/host_keys.dart';

/// Asks the user about each SSH host key no one trusted yet, one at a time,
/// while [child] is shown.
class const HostKeyPrompt({super.key, required final Widget child})
    extends ConsumerStatefulWidget {
  @override
  ConsumerState<HostKeyPrompt> createState() => _HostKeyPromptState();
}

class _HostKeyPromptState() extends ConsumerState<HostKeyPrompt> {
  HostKeyQuestion? _shown;

  @override
  void initState() {
    super.initState();
    // Also the questions asked before the workspace was built, such as by
    // a tab restored on start.
    ref.listenManual(
      hostKeyQuestionsProvider,
      (_, questions) => WidgetsBinding.instance.addPostFrameCallback(
        (_) => _show(ref.read(hostKeyQuestionsProvider).firstOrNull),
      ),
      fireImmediately: true,
    );
  }

  void _show(HostKeyQuestion? next) {
    if (!mounted || next == null || _shown != null) return;
    _shown = next;
    final answers = ref.read(hostKeyQuestionsProvider.notifier);
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => HostKeyDialog(question: next),
      ).whenComplete(() {
        _shown = null;
        // Closed without trusting: Cancel, Escape or the barrier. The next
        // question, if any, is shown once the answer removed this one.
        answers.answer(next, trust: false);
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _show(ref.read(hostKeyQuestionsProvider).firstOrNull),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Whether to trust an SSH server's key the app sees for the first time.
class const HostKeyDialog({super.key, required final HostKeyQuestion question})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final key = question.key;
    return ConfirmDialog(
      title: l.hostKeyTitle('${key.host}:${key.port}'),
      warning: l.hostKeyWarning,
      confirmLabel: l.hostKeyTrust,
      content: SelectableText(
        '${key.offered.type}\n${key.offered.fingerprint}',
        style: TextStyle(fontFamily: AppFonts.of(context).code),
      ),
      onConfirm: () {
        ref
            .read(hostKeyQuestionsProvider.notifier)
            .answer(question, trust: true);
        Navigator.of(context).pop();
      },
    );
  }
}
