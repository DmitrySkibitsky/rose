// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'ui_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class UiLocalizationsPl extends UiLocalizations {
  UiLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get search => 'Szukaj';

  @override
  String get cancel => 'Anuluj';

  @override
  String get nothingFound => 'Nic nie znaleziono';

  @override
  String get numberSmaller => 'Mniej';

  @override
  String get numberLarger => 'Więcej';

  @override
  String matchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dopasowania',
      many: '$count dopasowań',
      few: '$count dopasowania',
      one: '$count dopasowanie',
      zero: 'Brak dopasowań',
    );
    return '$_temp0';
  }

  @override
  String get moreActions => 'Więcej';

  @override
  String get minimizeWindow => 'Minimalizuj';

  @override
  String get maximizeWindow => 'Maksymalizuj';

  @override
  String get restoreWindow => 'Przywróć';

  @override
  String get closeWindow => 'Zamknij';

  @override
  String get selectAll => 'Zaznacz wszystko';

  @override
  String get deselectAll => 'Odznacz wszystko';
}
