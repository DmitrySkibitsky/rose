// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'ui_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class UiLocalizationsIt extends UiLocalizations {
  UiLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get search => 'Cerca';

  @override
  String get cancel => 'Annulla';

  @override
  String get nothingFound => 'Nessun risultato';

  @override
  String get numberSmaller => 'Diminuisci';

  @override
  String get numberLarger => 'Aumenta';

  @override
  String matchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count corrispondenze',
      one: '1 corrispondenza',
      zero: 'Nessuna corrispondenza',
    );
    return '$_temp0';
  }

  @override
  String get moreActions => 'Altro';

  @override
  String get minimizeWindow => 'Riduci a icona';

  @override
  String get maximizeWindow => 'Ingrandisci';

  @override
  String get restoreWindow => 'Ripristina';

  @override
  String get closeWindow => 'Chiudi';

  @override
  String get selectAll => 'Seleziona tutto';

  @override
  String get deselectAll => 'Deseleziona tutto';
}
