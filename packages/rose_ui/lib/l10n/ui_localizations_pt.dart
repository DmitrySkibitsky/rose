// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'ui_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class UiLocalizationsPt extends UiLocalizations {
  UiLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get search => 'Pesquisar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get nothingFound => 'Nada encontrado';

  @override
  String get numberSmaller => 'Diminuir';

  @override
  String get numberLarger => 'Aumentar';

  @override
  String matchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count correspondências',
      one: '1 correspondência',
      zero: 'Nenhuma correspondência',
    );
    return '$_temp0';
  }

  @override
  String get moreActions => 'Mais';

  @override
  String get minimizeWindow => 'Minimizar';

  @override
  String get maximizeWindow => 'Maximizar';

  @override
  String get restoreWindow => 'Restaurar';

  @override
  String get closeWindow => 'Fechar';

  @override
  String get selectAll => 'Selecionar tudo';

  @override
  String get deselectAll => 'Desmarcar tudo';
}
