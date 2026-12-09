import 'package:flutter/widgets.dart';

import '../l10n/ui_localizations.dart';

export '../l10n/ui_localizations.dart';

final _englishStrings = lookupUiLocalizations(const Locale('en'));

extension UiStringsContext on BuildContext {
  /// The shared widgets' strings in this context's locale; English where
  /// the app does not list [UiLocalizations.delegate] (a widget test that
  /// pumps a bare widget).
  UiLocalizations get uiStrings =>
      Localizations.of<UiLocalizations>(this, UiLocalizations) ??
      _englishStrings;
}
