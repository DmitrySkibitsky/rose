import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../l10n/l10n.dart';
import '../../state/privacy_policy.dart';

Future<void> showPrivacyPolicy(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const PrivacyPolicyDialog(),
);

class const PrivacyPolicyDialog({super.key}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<PrivacyPolicyDialog> createState() =>
      _PrivacyPolicyDialogState();
}

class _PrivacyPolicyDialogState() extends ConsumerState<PrivacyPolicyDialog> {
  /// A link the desktop did not open, told in place: a snack bar would sit
  /// under the dialog's barrier.
  Uri? _unopened;

  Future<void> _open(Uri uri) async {
    final opened = await ref.read(linkOpenerProvider)(uri);
    if (mounted) setState(() => _unopened = opened ? null : uri);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final font = UiFont.of(context);
    return AlertDialog(
      title: Text(l.settingPrivacyPolicyTitle),
      content: SizedBox(
        width: font.scale(560),
        height: font.scale(440),
        child: switch (ref.watch(privacyPolicyProvider)) {
          AsyncData(value: final blocks) => Column(
            crossAxisAlignment: .stretch,
            spacing: 8,
            children: [
              if (_unopened case final uri?)
                Alert(kind: .error, message: l.cannotOpenLink('$uri')),
              Expanded(
                child: GlidingScroll(
                  builder: (context, scroll) => SingleChildScrollView(
                    controller: scroll,
                    child: MarkdownView(
                      // The dialog's title says it, in the interface's
                      // language.
                      blocks: [
                        ...blocks.skipWhile(
                          (b) => b is MarkdownHeading && b.level == 1,
                        ),
                      ],
                      onLink: _open,
                    ),
                  ),
                ),
              ),
            ],
          ),
          AsyncError() => Alert(
            kind: .error,
            message: l.privacyPolicyUnreadable,
          ),
          _ => const SizedBox.shrink(),
        },
      ),
      actions: [
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context),
          child: Text(l.close),
        ),
      ],
    );
  }
}

/// The settings page's way to the policy.
class const ReadPrivacyPolicyButton({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => FilledButton.tonal(
    onPressed: () => showPrivacyPolicy(context),
    child: Text(context.l10n.readPrivacyPolicy),
  );
}
