// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'ui_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class UiLocalizationsZh extends UiLocalizations {
  UiLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get search => '搜索';

  @override
  String get cancel => '取消';

  @override
  String get nothingFound => '未找到任何内容';

  @override
  String get numberSmaller => '减小';

  @override
  String get numberLarger => '增大';

  @override
  String matchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个匹配',
      zero: '无匹配',
    );
    return '$_temp0';
  }

  @override
  String get moreActions => '更多';

  @override
  String get minimizeWindow => '最小化';

  @override
  String get maximizeWindow => '最大化';

  @override
  String get restoreWindow => '还原';

  @override
  String get closeWindow => '关闭';

  @override
  String get selectAll => '全选';

  @override
  String get deselectAll => '全部取消';
}
