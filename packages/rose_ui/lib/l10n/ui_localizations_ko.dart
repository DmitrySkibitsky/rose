// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'ui_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class UiLocalizationsKo extends UiLocalizations {
  UiLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get search => '검색';

  @override
  String get cancel => '취소';

  @override
  String get nothingFound => '찾은 항목 없음';

  @override
  String get numberSmaller => '줄이기';

  @override
  String get numberLarger => '늘리기';

  @override
  String matchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 일치',
      zero: '일치 항목 없음',
    );
    return '$_temp0';
  }

  @override
  String get moreActions => '더 보기';

  @override
  String get minimizeWindow => '최소화';

  @override
  String get maximizeWindow => '최대화';

  @override
  String get restoreWindow => '이전 크기로 복원';

  @override
  String get closeWindow => '닫기';

  @override
  String get selectAll => '모두 선택';

  @override
  String get deselectAll => '모두 선택 해제';
}
