import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// The interface's English strings: the source the translations follow,
/// and what a context without the app's localizations gets.
final englishStrings = lookupAppLocalizations(const Locale('en'));

/// The interface's languages, English first: Flutter falls back to the first
/// when none of the system's languages has a translation, and the generated
/// list is in alphabetical order.
final appLocales = [
  const Locale('en'),
  for (final locale in AppLocalizations.supportedLocales)
    if (locale.languageCode != 'en') locale,
];

extension L10nContext on BuildContext {
  /// The interface's strings in this context's locale; English where the
  /// app's localizations are not set up (a widget test that pumps a bare
  /// widget).
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ??
      englishStrings;
}
