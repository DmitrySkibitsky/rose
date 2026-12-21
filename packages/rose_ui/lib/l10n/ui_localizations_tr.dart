// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'ui_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class UiLocalizationsTr extends UiLocalizations {
  UiLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get search => 'Ara';

  @override
  String get cancel => 'İptal';

  @override
  String get nothingFound => 'Hiçbir şey bulunamadı';

  @override
  String get numberSmaller => 'Azalt';

  @override
  String get numberLarger => 'Artır';

  @override
  String matchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count eşleşme',
      one: '1 eşleşme',
      zero: 'Eşleşme yok',
    );
    return '$_temp0';
  }

  @override
  String get moreActions => 'Daha fazla';

  @override
  String get minimizeWindow => 'Simge durumuna küçült';

  @override
  String get maximizeWindow => 'Ekranı kapla';

  @override
  String get restoreWindow => 'Önceki boyuta getir';

  @override
  String get closeWindow => 'Kapat';

  @override
  String get selectAll => 'Tümünü seç';

  @override
  String get deselectAll => 'Tüm seçimi kaldır';
}
