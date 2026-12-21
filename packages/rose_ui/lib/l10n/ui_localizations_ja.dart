// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'ui_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class UiLocalizationsJa extends UiLocalizations {
  UiLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get search => '検索';

  @override
  String get cancel => 'キャンセル';

  @override
  String get nothingFound => '見つかりません';

  @override
  String get numberSmaller => '小さく';

  @override
  String get numberLarger => '大きく';

  @override
  String matchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件一致',
      zero: '一致なし',
    );
    return '$_temp0';
  }

  @override
  String get moreActions => 'その他';

  @override
  String get minimizeWindow => '最小化';

  @override
  String get maximizeWindow => '最大化';

  @override
  String get restoreWindow => '元のサイズに戻す';

  @override
  String get closeWindow => '閉じる';

  @override
  String get selectAll => 'すべて選択';

  @override
  String get deselectAll => 'すべて選択解除';
}
