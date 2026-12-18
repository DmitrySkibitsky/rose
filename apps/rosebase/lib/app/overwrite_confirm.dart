import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../l10n/l10n.dart';

/// Whether it is fine to write [path]: true when no file is there, otherwise
/// what the user answers to replacing it. The platform's save dialog does not
/// ask on every desktop, so the app does.
Future<bool> confirmOverwrite(BuildContext context, String path) async {
  if (!File(path).existsSync()) return true;
  final l = context.l10n;
  final replace = await showDialog<bool>(
    context: context,
    builder: (context) => ConfirmDialog(
      title: l.overwriteTitle(path.split(Platform.pathSeparator).last),
      warning: l.overwriteWarning,
      content: Text(path),
      confirmLabel: l.actionReplace,
      onConfirm: () => Navigator.of(context).pop(true),
    ),
  );
  return replace ?? false;
}
