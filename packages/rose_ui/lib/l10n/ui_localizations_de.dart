// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'ui_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class UiLocalizationsDe extends UiLocalizations {
  UiLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get search => 'Suchen';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get nothingFound => 'Nichts gefunden';

  @override
  String get numberSmaller => 'Kleiner';

  @override
  String get numberLarger => 'Größer';

  @override
  String matchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Treffer',
      one: '1 Treffer',
      zero: 'Keine Treffer',
    );
    return '$_temp0';
  }

  @override
  String get moreActions => 'Mehr';

  @override
  String get minimizeWindow => 'Minimieren';

  @override
  String get maximizeWindow => 'Maximieren';

  @override
  String get restoreWindow => 'Wiederherstellen';

  @override
  String get closeWindow => 'Schließen';

  @override
  String get selectAll => 'Alle auswählen';

  @override
  String get deselectAll => 'Alle abwählen';
}
