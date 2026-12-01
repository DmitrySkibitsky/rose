import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rose_ui/ui_strings.dart';
import 'package:rosebase/l10n/l10n.dart';

void main() {
  Locale resolve(List<Locale> system) =>
      basicLocaleListResolution(system, appLocales);

  test('a system language without a translation gets English', () {
    expect(resolve(const [Locale('fi', 'FI')]), const Locale('en'));
  });

  test("the system's first translated language wins", () {
    expect(
      resolve(const [Locale('fi', 'FI'), Locale('de', 'DE')]),
      const Locale('de'),
    );
    expect(resolve(const [Locale('pt', 'BR')]), const Locale('pt'));
  });

  test('every translation is offered once', () {
    expect(appLocales.toSet(), AppLocalizations.supportedLocales.toSet());
    expect(appLocales, hasLength(AppLocalizations.supportedLocales.length));
  });

  test('the shared widgets have a translation for every language', () {
    expect(UiLocalizations.supportedLocales.toSet(), containsAll(appLocales));
  });
}
