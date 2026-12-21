import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'ui_localizations_de.dart';
import 'ui_localizations_en.dart';
import 'ui_localizations_es.dart';
import 'ui_localizations_fr.dart';
import 'ui_localizations_it.dart';
import 'ui_localizations_ja.dart';
import 'ui_localizations_ko.dart';
import 'ui_localizations_pl.dart';
import 'ui_localizations_pt.dart';
import 'ui_localizations_ru.dart';
import 'ui_localizations_tr.dart';
import 'ui_localizations_uk.dart';
import 'ui_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of UiLocalizations
/// returned by `UiLocalizations.of(context)`.
///
/// Applications need to include `UiLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/ui_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: UiLocalizations.localizationsDelegates,
///   supportedLocales: UiLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the UiLocalizations.supportedLocales
/// property.
abstract class UiLocalizations {
  UiLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static UiLocalizations of(BuildContext context) {
    return Localizations.of<UiLocalizations>(context, UiLocalizations)!;
  }

  static const LocalizationsDelegate<UiLocalizations> delegate =
      _UiLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('ja'),
    Locale('ko'),
    Locale('pl'),
    Locale('pt'),
    Locale('ru'),
    Locale('tr'),
    Locale('uk'),
    Locale('zh'),
  ];

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @nothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get nothingFound;

  /// Tooltip of the button that decreases a number.
  ///
  /// In en, this message translates to:
  /// **'Smaller'**
  String get numberSmaller;

  /// Tooltip of the button that increases a number.
  ///
  /// In en, this message translates to:
  /// **'Larger'**
  String get numberLarger;

  /// No description provided for @matchCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No matches} =1{1 match} other{{count} matches}}'**
  String matchCount(int count);

  /// Tooltip of the button that lists a toolbar's actions it has no room for.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreActions;

  /// Button of the app's own title bar that minimizes the window.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get minimizeWindow;

  /// Button of the app's own title bar that maximizes the window.
  ///
  /// In en, this message translates to:
  /// **'Maximize'**
  String get maximizeWindow;

  /// Button of the app's own title bar that gives a maximized window back its own size.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreWindow;

  /// Button of the app's own title bar that closes the window.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeWindow;

  /// Ticks every choice found in a list with check boxes.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @deselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get deselectAll;
}

class _UiLocalizationsDelegate extends LocalizationsDelegate<UiLocalizations> {
  const _UiLocalizationsDelegate();

  @override
  Future<UiLocalizations> load(Locale locale) {
    return SynchronousFuture<UiLocalizations>(lookupUiLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'it',
    'ja',
    'ko',
    'pl',
    'pt',
    'ru',
    'tr',
    'uk',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_UiLocalizationsDelegate old) => false;
}

UiLocalizations lookupUiLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return UiLocalizationsDe();
    case 'en':
      return UiLocalizationsEn();
    case 'es':
      return UiLocalizationsEs();
    case 'fr':
      return UiLocalizationsFr();
    case 'it':
      return UiLocalizationsIt();
    case 'ja':
      return UiLocalizationsJa();
    case 'ko':
      return UiLocalizationsKo();
    case 'pl':
      return UiLocalizationsPl();
    case 'pt':
      return UiLocalizationsPt();
    case 'ru':
      return UiLocalizationsRu();
    case 'tr':
      return UiLocalizationsTr();
    case 'uk':
      return UiLocalizationsUk();
    case 'zh':
      return UiLocalizationsZh();
  }

  throw FlutterError(
    'UiLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
