// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'ui_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class UiLocalizationsEn extends UiLocalizations {
  UiLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get search => 'Search';

  @override
  String get cancel => 'Cancel';

  @override
  String get nothingFound => 'Nothing found';

  @override
  String get numberSmaller => 'Smaller';

  @override
  String get numberLarger => 'Larger';

  @override
  String matchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matches',
      one: '1 match',
      zero: 'No matches',
    );
    return '$_temp0';
  }

  @override
  String get moreActions => 'More';

  @override
  String get minimizeWindow => 'Minimize';

  @override
  String get maximizeWindow => 'Maximize';

  @override
  String get restoreWindow => 'Restore';

  @override
  String get closeWindow => 'Close';

  @override
  String get selectAll => 'Select all';

  @override
  String get deselectAll => 'Deselect all';
}
