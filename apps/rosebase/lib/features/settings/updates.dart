import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../l10n/l10n.dart';

/// "Update to 0.6.0", while a newer release is offered; opens its notes.
class const UpdateButton({super.key}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = ref.watch(updatesProvider.select((s) => s.latest));
    if (latest == null) return const SizedBox.shrink();
    return FilledButton.tonalIcon(
      style: FilledButton.styleFrom(
        visualDensity: .compact,
        tapTargetSize: .shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
      onPressed: () => showUpdateDialog(context),
      icon: const Icon(Icons.info_outline, size: 16),
      label: Text(
        context.l10n.updateButton('${latest.version}'),
        maxLines: 1,
        overflow: .ellipsis,
      ),
    );
  }
}

Future<void> showUpdateDialog(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const UpdateDialog());

/// The notes of every release offered, newest first, and how this
/// installation is updated.
class const UpdateDialog({super.key}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState() extends ConsumerState<UpdateDialog> {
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
    final offered = ref.watch(updatesProvider.select((s) => s.offered));
    final kind = ref.watch(installKindProvider);
    final latest = offered.firstOrNull;
    final asset = latest?.assetFor(kind);
    final howTo = _howTo(l, kind, asset?.name ?? '*${kind.assetSuffix}');
    return AlertDialog(
      title: Text(
        latest == null ? l.updateUpToDate : l.updateButton('${latest.version}'),
      ),
      content: SizedBox(
        width: font.scale(560),
        height: font.scale(440),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 12,
          children: [
            if (_unopened case final uri?)
              Alert(kind: .error, message: l.cannotOpenLink('$uri')),
            Expanded(
              child: GlidingScroll(
                builder: (context, scroll) => SingleChildScrollView(
                  controller: scroll,
                  child: MarkdownView(
                    blocks: [
                      for (final release in offered) ...[
                        MarkdownHeading(2, '${release.version}'),
                        ..._notes(release.notes),
                      ],
                    ],
                    onLink: _open,
                  ),
                ),
              ),
            ),
            MarkdownView(
              blocks: [
                MarkdownParagraph(
                  l.updateRunningVersion(ref.watch(appVersionProvider).version),
                ),
                if (howTo != null) MarkdownParagraph(howTo),
              ],
            ),
          ],
        ),
      ),
      actions: [
        if (latest != null)
          TextButton(
            onPressed: () => _open(latest.page),
            child: Text(l.updateReleasePage),
          ),
        TextButton(
          autofocus: asset == null,
          onPressed: () => Navigator.pop(context),
          child: Text(l.close),
        ),
        if (asset != null)
          FilledButton(
            autofocus: true,
            onPressed: () => _open(asset.download),
            child: Text(l.updateDownload),
          ),
      ],
    );
  }

  /// A release's notes; ones in Markdown the view does not know show as
  /// they are written.
  static List<MarkdownBlock> _notes(String notes) {
    try {
      return parseMarkdown(notes);
    } on FormatException {
      return [MarkdownParagraph(notes)];
    }
  }

  /// How an installation of [kind] is updated from [file], the release's
  /// file for it.
  static String? _howTo(AppLocalizations l, InstallKind kind, String file) =>
      switch (kind) {
        .appImage => l.updateHowToAppImage,
        .deb => l.updateHowToDeb(file),
        .flatpak => l.updateHowToFlatpak(file),
        .nix => l.updateHowToNix,
        .archive => l.updateHowToArchive,
        .macDiskImage => l.updateHowToMac,
        .windowsInstaller => l.updateHowToWindows,
        .development => null,
      };
}

/// The switch of the checks, what the last one found, and a button that
/// checks at once.
class const UpdateSetting({
  super.key,
  required final bool enabled,
  required final ValueChanged<bool> onChanged,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final status = ref.watch(updatesProvider);
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: .center,
      children: [
        Switch(value: enabled, onChanged: onChanged),
        if (status.enabled) ...[
          if (status.checking)
            Text(l.updateChecking)
          else if (status.latest != null)
            const UpdateButton()
          else if (status.failed)
            Alert(kind: .warning, message: l.updateCheckFailed, dense: true)
          else if (status.checked)
            Text(l.updateUpToDate),
          TextButton(
            onPressed: status.checking
                ? null
                : ref.read(updatesProvider.notifier).check,
            child: Text(l.checkForUpdatesNow),
          ),
        ],
      ],
    );
  }
}
