import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../l10n/l10n.dart';
import '../../state/password_questions.dart';

/// Asks the user for each password a data source needs (an encrypted
/// Access file), one at a time, while [child] is shown.
class const PasswordPrompt({super.key, required final Widget child})
    extends ConsumerStatefulWidget {
  @override
  ConsumerState<PasswordPrompt> createState() => _PasswordPromptState();
}

class _PasswordPromptState() extends ConsumerState<PasswordPrompt> {
  PasswordQuestion? _shown;

  @override
  void initState() {
    super.initState();
    // Also the questions asked before the workspace was built, such as by
    // a tab restored on start.
    ref.listenManual(
      passwordQuestionsProvider,
      (_, questions) => WidgetsBinding.instance.addPostFrameCallback(
        (_) => _show(ref.read(passwordQuestionsProvider).firstOrNull),
      ),
      fireImmediately: true,
    );
  }

  void _show(PasswordQuestion? next) {
    if (!mounted || next == null || _shown != null) return;
    _shown = next;
    final answers = ref.read(passwordQuestionsProvider.notifier);
    unawaited(
      showDialog<PasswordAnswer>(
        context: context,
        builder: (_) => PasswordDialog(question: next),
      ).then((answer) {
        _shown = null;
        answers.answer(next, answer);
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _show(ref.read(passwordQuestionsProvider).firstOrNull),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The password of a data source's file; pops with the answer, or null on
/// Cancel.
class const PasswordDialog({
  super.key,
  required final PasswordQuestion question,
}) extends StatefulWidget {
  @override
  State<PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState() extends State<PasswordDialog> {
  final _password = TextEditingController();
  var _remember = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _open() =>
      Navigator.of(context)
          .pop<PasswordAnswer>((password: _password.text, remember: _remember));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.passwordTitle(widget.question.profile.name)),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            if (widget.question.wrong) ...[
              Alert(kind: .error, message: l.passwordWrong),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _password,
              autofocus: true,
              obscureText: true,
              decoration: InputDecoration(labelText: l.fieldPassword),
              onSubmitted: (_) => _open(),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              value: _remember,
              onChanged: (v) => setState(() => _remember = v ?? false),
              title: Text(l.passwordRemember),
              controlAffinity: .leading,
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.uiStrings.cancel),
        ),
        FilledButton(onPressed: _open, child: Text(l.passwordOpen)),
      ],
    );
  }
}
