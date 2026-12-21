// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'ui_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class UiLocalizationsFr extends UiLocalizations {
  UiLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get search => 'Rechercher';

  @override
  String get cancel => 'Annuler';

  @override
  String get nothingFound => 'Aucun résultat';

  @override
  String get numberSmaller => 'Diminuer';

  @override
  String get numberLarger => 'Augmenter';

  @override
  String matchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count correspondances',
      one: '$count correspondance',
      zero: 'Aucune correspondance',
    );
    return '$_temp0';
  }

  @override
  String get moreActions => 'Plus';

  @override
  String get minimizeWindow => 'Réduire';

  @override
  String get maximizeWindow => 'Agrandir';

  @override
  String get restoreWindow => 'Restaurer';

  @override
  String get closeWindow => 'Fermer';

  @override
  String get selectAll => 'Tout sélectionner';

  @override
  String get deselectAll => 'Tout désélectionner';
}
