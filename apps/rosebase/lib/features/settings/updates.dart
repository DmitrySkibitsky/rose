import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../l10n/l10n.dart';

/// In the title bar while a newer release is offered; opens its notes. An
/// icon, as the bar has no room for its name, which the tooltip gives:
/// "Update to 0.6.0".
class const UpdateIconButton({super.key}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = ref.watch(updatesProvider.select((s) => s.latest));
    if (latest == null) return const SizedBox.shrink();
    return IconButton.filledTonal(
      tooltip: context.l10n.updateButton('${latest.version}'),
      iconSize: 18,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 28, height: 28),
      style: const ButtonStyle(tapTargetSize: .shrinkWrap),
      onPressed: () => showUpdateDialog(context),
      icon: const Icon(Icons.system_update_alt),
    );
  }
}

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
    final verifies = ref.watch(
      appSpecProvider.select((s) => s.releases?.verifiesDownloads ?? false),
    );
    final signed = kind.downloads && verifies
        ? latest?.signedAssetFor(kind)
        : null;
    final install = ref.watch(updateInstallProvider);
    final busy = install is InstallDownloading || install is InstallRestarting;
    final howTo = switch (signed) {
      null => _howTo(l, kind, asset?.name ?? '*${kind.assetSuffix}'),
      _ when kind.installsItself => l.updateHowToSelf,
      _ => l.updateHowToDownloadSelf,
    };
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
            if (signed != null) _InstallProgress(install, kind: kind),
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
        if (signed == null && asset != null)
          FilledButton(
            autofocus: true,
            onPressed: () => _open(asset.download),
            child: Text(l.updateDownload),
          ),
        // When the app could not install the release, the user still can.
        if (signed != null && install is InstallFailed && asset != null)
          TextButton(
            onPressed: () => _open(asset.download),
            child: Text(l.updateDownloadInBrowser),
          ),
        if (signed != null && install is! InstallDownloaded)
          FilledButton(
            autofocus: true,
            onPressed: busy
                ? null
                : () => unawaited(
                    ref.read(updateInstallProvider.notifier).install(signed),
                  ),
            child: Text(
              kind.installsItself ? l.updateInstall : l.updateDownload,
            ),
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

/// How far the app is in installing a release, or why it did not.
class const _InstallProgress(
  final UpdateInstallState state, {
  required final InstallKind kind,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    Widget working(double? done, String text) => Column(
      crossAxisAlignment: .stretch,
      spacing: 4,
      children: [
        LinearProgressIndicator(value: done),
        Text(text),
      ],
    );
    return switch (state) {
      InstallIdle() => const SizedBox.shrink(),
      InstallDownloading(:final received, :final total) => working(
        total == null || total == 0 ? null : received / total,
        l.updateDownloading,
      ),
      InstallRestarting() => working(null, l.updateRestarting),
      InstallDownloaded(:final command) => Column(
        crossAxisAlignment: .stretch,
        spacing: 8,
        children: [
          Alert(kind: .success, message: l.updateDownloaded),
          _Command(command),
        ],
      ),
      InstallFailed(:final failure) => Alert(
        kind: switch (failure) {
          // The release is in place: only the restart is left to the user.
          .restart => .warning,
          .network || .rejected || .unwritable || .install => .error,
        },
        message: switch (failure) {
          .network => l.updateFailedNetwork,
          .rejected => l.updateFailedRejected,
          .unwritable when kind.downloadsForUser => l.updateFailedUnsaved,
          .unwritable => l.updateFailedUnwritable,
          .install => l.updateFailedInstall,
          .restart => l.updateFailedRestart,
        },
      ),
    };
  }
}

/// A shell command to run, in the code font, with a button that copies it.
class const _Command(final String command) extends StatefulWidget {
  @override
  State<_Command> createState() => _CommandState();
}

class _CommandState() extends State<_Command> {
  var _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.command));
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(Corners.item),
      ),
      padding: const EdgeInsetsDirectional.only(start: 10, end: 4),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: SelectableText(
              widget.command,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: AppFonts.of(context).code,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: _copy,
            icon: Icon(_copied ? Icons.check : Icons.copy_outlined, size: 16),
            label: Text(_copied ? l.updateCommandCopied : l.copy),
          ),
        ],
      ),
    );
  }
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
    final shown = status.enabled
        ? switch (status) {
            UpdateStatus(checking: true) => Text(l.updateChecking),
            UpdateStatus(latest: _?) => const UpdateButton(),
            UpdateStatus(failed: true) => Alert(
              kind: .warning,
              message: l.updateCheckFailed,
              dense: true,
            ),
            UpdateStatus(checked: true) => Text(l.updateUpToDate),
            _ => null,
          }
        : null;
    // The switch and the button set the width, whatever the status says:
    // a wider status would wrap the setting's text anew.
    return IntrinsicWidth(
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            mainAxisSize: .min,
            spacing: 12,
            children: [
              Switch(value: enabled, onChanged: onChanged),
              TextButton(
                onPressed: !status.enabled || status.checking
                    ? null
                    : ref.read(updatesProvider.notifier).check,
                child: Text(l.checkForUpdatesNow),
              ),
            ],
          ),
          if (shown != null)
            _NoWidth(
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: DefaultTextStyle.merge(textAlign: .end, child: shown),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Asks for no width of its own: in an [IntrinsicWidth], its siblings set
/// the width, and it wraps in it.
class const _NoWidth({super.child}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderNoWidth();
}

class _RenderNoWidth() extends RenderProxyBox {
  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => 0;
}
