import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../app/file_dialogs.dart';
import '../../app/overwrite_confirm.dart';
import '../../l10n/l10n.dart';
import '../../state/app_spec.dart';
import '../../state/settings.dart';

/// Saves the settings to a file and takes them from one, and goes back to
/// the settings an import replaced.
class const SettingsFileSetting({super.key}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final canRestore = ref.watch(settingsTransferProvider);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: () => exportSettings(context, ref),
          icon: const Icon(Icons.file_upload_outlined, size: 18),
          label: Text(l.settingsExport),
        ),
        OutlinedButton.icon(
          onPressed: () => importSettings(context, ref),
          icon: const Icon(Icons.file_download_outlined, size: 18),
          label: Text(l.settingsImport),
        ),
        if (canRestore)
          TextButton.icon(
            onPressed: () {
              ref.read(settingsTransferProvider.notifier).restore();
              showAlert(
                ScaffoldMessenger.of(context),
                .success,
                l.settingsRestored,
              );
            },
            icon: const Icon(Icons.undo, size: 18),
            label: Text(l.settingsRestore),
          ),
      ],
    );
  }
}

Future<void> exportSettings(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  final path = await ref.read(saveFileChooserProvider)(
    suggestedName: '${appName.toLowerCase()}-settings.json',
    label: l.settingsFileType,
    extension: 'json',
  );
  if (path == null || !context.mounted) return;
  if (!await confirmOverwrite(context, path)) return;
  try {
    await File(path).writeAsString(
      ref.read(settingsTransferProvider.notifier).export().encode(),
    );
  } on FileSystemException catch (e) {
    showAlert(messenger, .error, l.cannotSave(e.message));
    return;
  }
  showAlert(messenger, .success, l.settingsExported(path));
}

/// Reads a settings file, shows what it changes and takes it once the user
/// confirms.
Future<void> importSettings(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  void fail(String message) => showAlert(messenger, .error, message);
  final l = context.l10n;
  final path = await ref.read(openFileChooserProvider)(
    label: l.settingsFileType,
    extensions: const ['json'],
    allFilesLabel: l.fileTypeAll,
  );
  if (path == null || !context.mounted) return;
  final SettingsFile file;
  try {
    file = SettingsFile.decode(await File(path).readAsString(), app: appName);
  } on FileSystemException catch (e) {
    return fail(l.cannotRead(path, e.message));
  } on FormatException {
    // Not text.
    return fail(l.cannotRead(path, l.settingsNotSettingsFile));
  } on SettingsFileRefused catch (e) {
    return fail(l.cannotRead(path, settingsRefusal(l, e)));
  }
  if (context.mounted) await confirmImport(context, ref, file);
}

/// Why a settings file is not read, to follow "Cannot read …:".
String settingsRefusal(AppLocalizations l, SettingsFileRefused refusal) =>
    switch (refusal) {
      NotSettingsFile() => l.settingsNotSettingsFile,
      OtherAppsSettings(:final app) => l.settingsOtherApp(app),
      NewerSettingsFile(:final appVersion) => l.settingsNewer(appVersion),
    };

/// Shows what [file] changes and takes it once the user confirms.
Future<void> confirmImport(
  BuildContext context,
  WidgetRef ref,
  SettingsFile file,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  final transfer = ref.read(settingsTransferProvider.notifier);
  final changes = transfer.changesOf(file);
  if (changes.isEmpty) {
    showAlert(messenger, .info, l.settingsSame);
    return;
  }
  await showDialog<void>(
    context: context,
    builder: (context) => ConfirmDialog(
      title: l.settingsImportTitle,
      warning: l.settingsImportWarning,
      confirmLabel: l.settingsImportConfirm,
      content: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        spacing: 4,
        children: [
          Text(l.settingsImportChanges),
          for (final setting in changes)
            Text('•  ${portableSettingTitle(l, setting)}'),
        ],
      ),
      onConfirm: () {
        transfer.import(file);
        Navigator.pop(context);
        showAlert(messenger, .success, l.settingsImported);
      },
    ),
  );
}

/// The name the settings page gives [setting].
String portableSettingTitle(AppLocalizations l, PortableSetting setting) =>
    switch (setting) {
      ShellSetting() => switch (setting) {
        .language => l.settingLanguageTitle,
        .theme => l.settingThemeTitle,
        .lightColorTheme => l.settingLightSchemeTitle,
        .darkColorTheme => l.settingDarkSchemeTitle,
        .highContrast => l.settingHighContrastTitle,
        .interfaceFont => l.settingInterfaceFontTitle,
        .uiFontSize => l.settingInterfaceFontSizeTitle,
        .uiScale => l.settingInterfaceScaleTitle,
        .tabPlacement => l.settingTabPlacementTitle,
        .checkForUpdates => l.settingUpdatesTitle,
        .windowButtons => l.settingWindowButtonsTitle,
        .keymap => l.settingsCategoryKeymap,
      },
      DbSetting() => switch (setting) {
        .gridFont => l.settingGridFontTitle,
        .editorFont => l.settingEditorFontTitle,
        .fontSize => l.settingGridFontSizeTitle,
        .rowHeight => l.settingRowHeightTitle,
        .pageSize => l.settingPageSizeTitle,
        .confirmSubmit => l.settingConfirmSubmitTitle,
        .groupTables => l.settingGroupTablesTitle,
        .groupTabs => l.settingGroupTabsTitle,
        .softWrap => l.settingSoftWrapTitle,
        .inlineHints => l.settingInlineHintsTitle,
      },
      // Only the shell's and the app's settings are portable (rosebaseSpec).
      _ => throw ArgumentError.value(setting, 'setting'),
    };
