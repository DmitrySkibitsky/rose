// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'ui_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class UiLocalizationsRu extends UiLocalizations {
  UiLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get search => 'Поиск';

  @override
  String get cancel => 'Отмена';

  @override
  String get nothingFound => 'Ничего не найдено';

  @override
  String get numberSmaller => 'Меньше';

  @override
  String get numberLarger => 'Больше';

  @override
  String matchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count совпадения',
      many: '$count совпадений',
      few: '$count совпадения',
      one: '$count совпадение',
      zero: 'Нет совпадений',
    );
    return '$_temp0';
  }

  @override
  String get moreActions => 'Ещё';

  @override
  String get minimizeWindow => 'Свернуть';

  @override
  String get maximizeWindow => 'Развернуть';

  @override
  String get restoreWindow => 'Восстановить';

  @override
  String get closeWindow => 'Закрыть';

  @override
  String get selectAll => 'Выбрать все';

  @override
  String get deselectAll => 'Снять все';
}
