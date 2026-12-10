import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../app/branding.dart';
import '../../l10n/l10n.dart';

/// The running version and build, and a button that copies them with the
/// system for a problem report.
class const VersionInfo({super.key}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final version = ref.watch(appVersionProvider);
    return Row(
      mainAxisSize: .min,
      spacing: 4,
      children: [
        SelectableText(
          version.buildNumber.isEmpty
              ? version.version
              : l.versionWithBuild(version.version, version.buildNumber),
        ),
        IconButton(
          tooltip: l.copyVersionTooltip,
          iconSize: 18,
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            await Clipboard.setData(
              ClipboardData(text: version.describe(appName)),
            );
            if (messenger.mounted) {
              showAlert(messenger, .success, l.versionCopied);
            }
          },
          icon: const Icon(Icons.copy_outlined),
        ),
      ],
    );
  }
}

/// Opens the licences of the app and of every package it is built with.
class const LicencesButton({super.key}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => FilledButton.tonal(
    onPressed: () => showLicensePage(
      context: context,
      applicationName: appName,
      applicationVersion: ref.read(appVersionProvider).full,
      applicationIcon: Padding(
        padding: const EdgeInsets.all(8),
        child: Image.asset(
          appIconAsset,
          height: UiFont.of(context).scale(48),
          excludeFromSemantics: true,
        ),
      ),
      // The repository's LICENSE: legal text, not translated.
      applicationLegalese: 'MIT License. Copyright (c) 2026 Dmitry Skibitsky',
    ),
    child: Text(context.l10n.showLicences),
  );
}

/// Opens [link] in the browser, or says why it did not.
class const OpenLinkButton(final AppLink link, {super.key})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => FilledButton.tonal(
    onPressed: () async {
      final messenger = ScaffoldMessenger.of(context);
      final failed = context.l10n.cannotOpenLink(link.address);
      final opened = await ref.read(linkOpenerProvider)(link.uri);
      if (!opened && messenger.mounted) showAlert(messenger, .error, failed);
    },
    child: Text(context.l10n.openLinkButton),
  );
}
