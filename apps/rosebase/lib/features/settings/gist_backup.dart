import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../l10n/l10n.dart';
import '../../state/gist_backup.dart';
import 'settings_file.dart';

/// Signs in to GitHub, and saves the settings to the gist or restores
/// them from it.
class const GistBackupSetting({super.key}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<GistBackupSetting> createState() => _GistBackupSettingState();
}

class _GistBackupSettingState() extends ConsumerState<GistBackupSetting> {
  /// A call to GitHub runs: the buttons wait for it.
  var _busy = false;

  Future<void> _run(
    Future<void> Function(ScaffoldMessengerState, AppLocalizations) work,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    setState(() => _busy = true);
    try {
      await work(messenger, l);
    } on GitHubUnauthorized {
      showAlert(messenger, .warning, l.gistSignInAgain);
    } on Exception {
      // The notifier logs it.
      showAlert(messenger, .error, l.gistFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() => _run((messenger, l) async {
    await ref.read(gistBackupProvider.notifier).save();
    showAlert(messenger, .success, l.gistSaved);
  });

  Future<void> _restore() async {
    SettingsFile? file;
    await _run((messenger, l) async {
      try {
        file = await ref.read(gistBackupProvider.notifier).fetch();
      } on SettingsFileRefused catch (e) {
        showAlert(messenger, .error, l.gistNotRead(settingsRefusal(l, e)));
        return;
      }
      if (file == null) showAlert(messenger, .info, l.gistEmpty);
    });
    // After the wait: the buttons are back while the user looks at it.
    if (file case final file? when mounted) {
      await confirmImport(context, ref, file);
    }
  }

  Future<void> _signIn() async {
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    final login = await showDialog<String>(
      context: context,
      builder: (_) => const GitHubSignInDialog(),
    );
    if (login != null) showAlert(messenger, .success, l.gistSignedIn(login));
  }

  Future<void> _signOut() => _run((messenger, l) async {
    await ref.read(gistBackupProvider.notifier).signOut();
    showAlert(messenger, .info, l.gistSignedOut);
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final login = ref.watch(gistBackupProvider);
    if (login == null) {
      return Align(
        alignment: .centerLeft,
        child: OutlinedButton.icon(
          onPressed: _signIn,
          icon: const Icon(Icons.login, size: 18),
          label: Text(l.gistSignIn),
        ),
      );
    }
    return Column(
      crossAxisAlignment: .start,
      spacing: 8,
      children: [
        Text(l.gistSignedIn(login)),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: .center,
          children: [
            OutlinedButton.icon(
              onPressed: _busy ? null : _save,
              icon: const Icon(Icons.cloud_upload_outlined, size: 18),
              label: Text(l.gistSave),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : _restore,
              icon: const Icon(Icons.cloud_download_outlined, size: 18),
              label: Text(l.gistRestore),
            ),
            TextButton.icon(
              onPressed: _busy ? null : _signOut,
              icon: const Icon(Icons.logout, size: 18),
              label: Text(l.gistSignOut),
            ),
            // Its room is kept: the buttons do not move when it shows.
            SizedBox.square(
              dimension: 16,
              child: _busy
                  ? const CircularProgressIndicator(strokeWidth: 2)
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}

/// GitHub's device flow: shows the code the user enters on GitHub and
/// waits for it; closes with the account's name.
class const GitHubSignInDialog({super.key}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<GitHubSignInDialog> createState() => _GitHubSignInDialogState();
}

class _GitHubSignInDialogState() extends ConsumerState<GitHubSignInDialog> {
  DeviceCode? _code;
  String? _error;

  /// Closed: the wait for GitHub stops at its next question.
  var _closed = false;

  @override
  void initState() {
    super.initState();
    // Providers cannot change while the tree builds.
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_signIn()));
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }

  Future<void> _signIn() async {
    final l = context.l10n;
    final backup = ref.read(gistBackupProvider.notifier);
    try {
      final code = await backup.startSignIn();
      if (!mounted) return;
      setState(() => _code = code);
      final login = await backup.finishSignIn(code, cancelled: () => _closed);
      if (mounted && login != null) Navigator.pop(context, login);
    } on GitHubSignInFailed catch (e) {
      if (mounted) {
        setState(
          () => _error = switch (e.reason) {
            .denied => l.gitHubDenied,
            .expired => l.gitHubExpired,
          },
        );
      }
    } on Exception {
      if (mounted) setState(() => _error = l.gistFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final code = _code;
    return AlertDialog(
      title: Text(l.gitHubSignInTitle),
      content: SizedBox(
        width: UiFont.of(context).scale(420),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .start,
          spacing: 12,
          children: [
            if (code != null) ...[
              Text(l.gitHubSignInSteps),
              Center(
                child: SelectableText(
                  code.userCode,
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontFamily: 'monospace', letterSpacing: 2),
                ),
              ),
              Wrap(
                spacing: 8,
                alignment: .center,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => unawaited(
                      Clipboard.setData(ClipboardData(text: code.userCode)),
                    ),
                    icon: const Icon(Icons.copy, size: 18),
                    label: Text(l.gitHubCopyCode),
                  ),
                  FilledButton.icon(
                    autofocus: true,
                    onPressed: () => unawaited(
                      ref.read(linkOpenerProvider)(code.verificationUri),
                    ),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: Text(l.gitHubOpen),
                  ),
                ],
              ),
            ],
            if (_error case final error?)
              Alert(kind: .error, message: error)
            else
              Row(
                spacing: 8,
                children: [
                  const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  Expanded(
                    child: Text(
                      code == null ? l.gitHubConnecting : l.gitHubWaiting,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
      ],
    );
  }
}
