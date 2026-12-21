// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'ui_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class UiLocalizationsEs extends UiLocalizations {
  UiLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get search => 'Buscar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get nothingFound => 'No se encontró nada';

  @override
  String get numberSmaller => 'Reducir';

  @override
  String get numberLarger => 'Aumentar';

  @override
  String matchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count coincidencias',
      one: '1 coincidencia',
      zero: 'Sin coincidencias',
    );
    return '$_temp0';
  }

  @override
  String get moreActions => 'Más';

  @override
  String get minimizeWindow => 'Minimizar';

  @override
  String get maximizeWindow => 'Maximizar';

  @override
  String get restoreWindow => 'Restaurar';

  @override
  String get closeWindow => 'Cerrar';

  @override
  String get selectAll => 'Seleccionar todo';

  @override
  String get deselectAll => 'Deseleccionar todo';
}
