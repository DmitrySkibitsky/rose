// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'ui_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class UiLocalizationsUk extends UiLocalizations {
  UiLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get search => 'Пошук';

  @override
  String get cancel => 'Скасувати';

  @override
  String get nothingFound => 'Нічого не знайдено';

  @override
  String get numberSmaller => 'Менше';

  @override
  String get numberLarger => 'Більше';

  @override
  String matchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count збігу',
      many: '$count збігів',
      few: '$count збіги',
      one: '$count збіг',
      zero: 'Немає збігів',
    );
    return '$_temp0';
  }

  @override
  String get moreActions => 'Ще';

  @override
  String get minimizeWindow => 'Згорнути';

  @override
  String get maximizeWindow => 'Розгорнути';

  @override
  String get restoreWindow => 'Відновити';

  @override
  String get closeWindow => 'Закрити';

  @override
  String get selectAll => 'Вибрати всі';

  @override
  String get deselectAll => 'Зняти всі';
}
