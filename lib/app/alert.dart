import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// How what an [Alert] says went: its colour and icon.
enum AlertKind {
  info(Icons.info_outline),
  success(Icons.check_circle_outline),
  warning(Icons.warning_amber_rounded),
  error(Icons.error_outline);

  const AlertKind(this.icon);

  final IconData icon;

  Color colorIn(StatusColors colors) => switch (this) {
    info => colors.info,
    success => colors.success,
    warning => colors.warning,
    error => colors.error,
  };
}

/// A message to the user in a rounded frame tinted by its [kind], with the
/// kind's icon: every error, warning and notice the app shows is one
/// (`docs/architecture/004-interface.md#visual-style`).
///
/// [dense] fits a line of a list, such as a row of the database tree: one
/// line, cut with an ellipsis, the whole message in a tooltip.
class Alert extends StatelessWidget {
  const Alert({
    super.key,
    required this.kind,
    required this.message,
    this.title,
    this.code = false,
    this.dense = false,
  });

  final AlertKind kind;
  final String message;

  /// A line over the message, such as where an error happened.
  final String? title;

  /// The message is code or a server's text: in the code font.
  final bool code;
  final bool dense;

  /// The frame's fill: the kind's colour over the surface, opaque so the
  /// alert reads the same over anything, a snack bar's shadow included.
  static Color fill(BuildContext context, AlertKind kind) => Color.alphaBlend(
    kind.colorIn(StatusColors.from(context)).withValues(alpha: 0.1),
    Theme.of(context).colorScheme.surface,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = kind.colorIn(StatusColors.from(context));
    final decoration = BoxDecoration(
      color: fill(context, kind),
      border: Border.all(color: color.withValues(alpha: 0.55)),
      borderRadius: BorderRadius.circular(dense ? Corners.item : Corners.card),
    );
    final messageStyle =
        (dense ? theme.textTheme.bodySmall : theme.textTheme.bodyMedium)
            ?.copyWith(
              color: theme.colorScheme.onSurface,
              fontFamily: code ? AppFonts.of(context).code : null,
            );
    if (dense) {
      return Tooltip(
        message: message,
        child: Container(
          decoration: decoration,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(kind.icon, size: 14, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  message,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: messageStyle,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Container(
      decoration: decoration,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(kind.icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title case final title?) ...[
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(color: color),
                  ),
                  const SizedBox(height: 4),
                ],
                // Selectable: an error is often copied into a search or a
                // report.
                SelectableText(message, style: messageStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows [message] as an [Alert] of [kind] at the bottom of the window,
/// in place of a plain snack bar.
void showAlert(
  ScaffoldMessengerState messenger,
  AlertKind kind,
  String message,
) {
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      content: Material(
        type: MaterialType.transparency,
        child: Alert(kind: kind, message: message),
      ),
    ),
  );
}
