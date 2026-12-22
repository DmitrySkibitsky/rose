import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_pl.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_tr.dart';
import 'app_localizations_uk.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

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

  /// No description provided for @settingsCategoryAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsCategoryAppearance;

  /// No description provided for @settingsCategoryTabs.
  ///
  /// In en, this message translates to:
  /// **'Tabs'**
  String get settingsCategoryTabs;

  /// No description provided for @settingsCategoryDataViews.
  ///
  /// In en, this message translates to:
  /// **'Data views'**
  String get settingsCategoryDataViews;

  /// Settings category of the SQL editor.
  ///
  /// In en, this message translates to:
  /// **'SQL editor'**
  String get settingsCategoryEditor;

  /// A choice that follows the desktop's own setting: the system's language or font.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get systemDefault;

  /// No description provided for @settingLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingLanguageTitle;

  /// No description provided for @settingLanguageDescription.
  ///
  /// In en, this message translates to:
  /// **'The language of the interface. System default follows the desktop\'s language.'**
  String get settingLanguageDescription;

  /// Comma-separated search words that find the setting without being shown. Translate them and add words users of the language would search for.
  ///
  /// In en, this message translates to:
  /// **'locale, translation, localization, interface language'**
  String get settingLanguageKeywords;

  /// No description provided for @settingThemeTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingThemeTitle;

  /// No description provided for @settingThemeDescription.
  ///
  /// In en, this message translates to:
  /// **'Light or dark colours, or whichever the system uses.'**
  String get settingThemeDescription;

  /// Comma-separated search words, see settingLanguageKeywords.
  ///
  /// In en, this message translates to:
  /// **'color, colour, dark mode, night, scheme'**
  String get settingThemeKeywords;

  /// No description provided for @themeModeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeModeSystem;

  /// No description provided for @themeModeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeModeLight;

  /// No description provided for @themeModeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeModeDark;

  /// No description provided for @settingLightSchemeTitle.
  ///
  /// In en, this message translates to:
  /// **'Light colour scheme'**
  String get settingLightSchemeTitle;

  /// No description provided for @settingLightSchemeDescription.
  ///
  /// In en, this message translates to:
  /// **'Colours of the interface, the data grid and the SQL editor in the light theme.'**
  String get settingLightSchemeDescription;

  /// No description provided for @settingDarkSchemeTitle.
  ///
  /// In en, this message translates to:
  /// **'Dark colour scheme'**
  String get settingDarkSchemeTitle;

  /// No description provided for @settingDarkSchemeDescription.
  ///
  /// In en, this message translates to:
  /// **'Colours of the interface, the data grid and the SQL editor in the dark theme.'**
  String get settingDarkSchemeDescription;

  /// Comma-separated search words, see settingLanguageKeywords.
  ///
  /// In en, this message translates to:
  /// **'color, colour, palette, syntax, highlighting'**
  String get settingSchemeKeywords;

  /// No description provided for @settingHighContrastTitle.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get settingHighContrastTitle;

  /// No description provided for @settingHighContrastDescription.
  ///
  /// In en, this message translates to:
  /// **'Raises the contrast of text, lines and syntax colours in either colour scheme.'**
  String get settingHighContrastDescription;

  /// Comma-separated search words, see settingLanguageKeywords.
  ///
  /// In en, this message translates to:
  /// **'contrast, accessibility, a11y, readability, color, colour'**
  String get settingHighContrastKeywords;

  /// No description provided for @settingInterfaceFontTitle.
  ///
  /// In en, this message translates to:
  /// **'Interface font'**
  String get settingInterfaceFontTitle;

  /// No description provided for @settingInterfaceFontDescription.
  ///
  /// In en, this message translates to:
  /// **'Panels, tabs, menus and dialogs. By default Inter, which comes with the app.'**
  String get settingInterfaceFontDescription;

  /// Comma-separated search words of every font setting, see settingLanguageKeywords.
  ///
  /// In en, this message translates to:
  /// **'typeface, family, text'**
  String get settingFontKeywords;

  /// No description provided for @settingInterfaceFontSizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Interface font size'**
  String get settingInterfaceFontSizeTitle;

  /// No description provided for @settingInterfaceFontSizeDescription.
  ///
  /// In en, this message translates to:
  /// **'Panels, tabs, menus and dialogs, from {min} to {max}; tables and the SQL editor have their own.'**
  String settingInterfaceFontSizeDescription(int min, int max);

  /// Comma-separated search words of every font size setting, see settingLanguageKeywords.
  ///
  /// In en, this message translates to:
  /// **'text, typeface, points, bigger, smaller'**
  String get settingFontSizeKeywords;

  /// No description provided for @settingInterfaceScaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Interface scale'**
  String get settingInterfaceScaleTitle;

  /// No description provided for @settingInterfaceScaleDescription.
  ///
  /// In en, this message translates to:
  /// **'The size of the whole interface.'**
  String get settingInterfaceScaleDescription;

  /// The zoom commands' shortcuts, such as Ctrl+= and Ctrl+-.
  ///
  /// In en, this message translates to:
  /// **'The size of the whole interface. {zoomIn} and {zoomOut} zoom, {reset} resets.'**
  String settingInterfaceScaleDescriptionWithKeys(
    String zoomIn,
    String zoomOut,
    String reset,
  );

  /// Comma-separated search words, see settingLanguageKeywords.
  ///
  /// In en, this message translates to:
  /// **'zoom, magnify, dpi, bigger, smaller'**
  String get settingInterfaceScaleKeywords;

  /// No description provided for @settingTabPlacementTitle.
  ///
  /// In en, this message translates to:
  /// **'Tab placement'**
  String get settingTabPlacementTitle;

  /// No description provided for @settingTabPlacementDescription.
  ///
  /// In en, this message translates to:
  /// **'A row of tabs over the open tab, or a resizable column on the right.'**
  String get settingTabPlacementDescription;

  /// Comma-separated search words, see settingLanguageKeywords.
  ///
  /// In en, this message translates to:
  /// **'position, layout, side, vertical, horizontal'**
  String get settingTabPlacementKeywords;

  /// No description provided for @tabPlacementTop.
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get tabPlacementTop;

  /// No description provided for @tabPlacementRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get tabPlacementRight;

  /// The data grid's font, in the Data views category.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get settingGridFontTitle;

  /// No description provided for @settingGridFontDescription.
  ///
  /// In en, this message translates to:
  /// **'Text in the data grid. By default JetBrains Mono, which comes with the app.'**
  String get settingGridFontDescription;

  /// Comma-separated search words added to settingFontKeywords, see settingLanguageKeywords.
  ///
  /// In en, this message translates to:
  /// **'grid, table'**
  String get settingGridFontKeywords;

  /// No description provided for @settingGridFontSizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Font size'**
  String get settingGridFontSizeTitle;

  /// No description provided for @settingGridFontSizeDescription.
  ///
  /// In en, this message translates to:
  /// **'Text in the data grid, from {min} to {max}; the SQL editor uses one point more.'**
  String settingGridFontSizeDescription(int min, int max);

  /// No description provided for @settingRowHeightTitle.
  ///
  /// In en, this message translates to:
  /// **'Row height'**
  String get settingRowHeightTitle;

  /// No description provided for @settingRowHeightDescription.
  ///
  /// In en, this message translates to:
  /// **'The height of a data grid row, in logical pixels; never less than the font size needs.'**
  String get settingRowHeightDescription;

  /// Comma-separated search words, see settingLanguageKeywords.
  ///
  /// In en, this message translates to:
  /// **'line, spacing, density, compact'**
  String get settingRowHeightKeywords;

  /// No description provided for @settingPageSizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Page size'**
  String get settingPageSizeTitle;

  /// No description provided for @settingPageSizeDescription.
  ///
  /// In en, this message translates to:
  /// **'Rows a query fetches before it pauses; a table tab can pick its own.'**
  String get settingPageSizeDescription;

  /// Comma-separated search words, see settingLanguageKeywords.
  ///
  /// In en, this message translates to:
  /// **'limit, fetch, pagination, paging, results'**
  String get settingPageSizeKeywords;

  /// A page size that fetches every row.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get pageSizeAll;

  /// The SQL editor's font, in the SQL editor category.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get settingEditorFontTitle;

  /// No description provided for @settingEditorFontDescription.
  ///
  /// In en, this message translates to:
  /// **'The SQL editor and SQL elsewhere: filters, DDL, values. By default JetBrains Mono, which comes with the app.'**
  String get settingEditorFontDescription;

  /// Comma-separated search words added to settingFontKeywords, see settingLanguageKeywords.
  ///
  /// In en, this message translates to:
  /// **'console, code, monospace'**
  String get settingEditorFontKeywords;

  /// No description provided for @settingSoftWrapTitle.
  ///
  /// In en, this message translates to:
  /// **'Wrap long lines'**
  String get settingSoftWrapTitle;

  /// No description provided for @settingSoftWrapDescription.
  ///
  /// In en, this message translates to:
  /// **'A line too long for the SQL editor goes on below; off, the editor scrolls sideways and keeps its scrollbar exact in long scripts.'**
  String get settingSoftWrapDescription;

  /// No description provided for @settingSoftWrapKeywords.
  ///
  /// In en, this message translates to:
  /// **'wrap, soft wrap, word wrap, long lines'**
  String get settingSoftWrapKeywords;

  /// No description provided for @settingInlineHintsTitle.
  ///
  /// In en, this message translates to:
  /// **'Show names in statements'**
  String get settingInlineHintsTitle;

  /// No description provided for @settingInlineHintsDescription.
  ///
  /// In en, this message translates to:
  /// **'Shows the column a value goes into before it, and the parameter a literal is passed for, in the SQL editor.'**
  String get settingInlineHintsDescription;

  /// No description provided for @settingInlineHintsKeywords.
  ///
  /// In en, this message translates to:
  /// **'hints, inlay hints, parameter names, column names, insert'**
  String get settingInlineHintsKeywords;

  /// No description provided for @settingsNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No settings match \"{query}\"'**
  String settingsNoMatch(String query);

  /// No description provided for @settingsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get settingsSearchHint;

  /// No description provided for @clearSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear (Esc)'**
  String get clearSearchTooltip;

  /// No description provided for @fontSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search fonts'**
  String get fontSearchHint;

  /// No description provided for @fontListFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not list the installed fonts.'**
  String get fontListFailed;

  /// No description provided for @fontNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No fonts match.'**
  String get fontNoMatch;

  /// No description provided for @tabSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search tabs'**
  String get tabSearchHint;

  /// No description provided for @noTabsHint.
  ///
  /// In en, this message translates to:
  /// **'Double-click a data source to open a console, or a table to see its data'**
  String get noTabsHint;

  /// No description provided for @settingsButtonTooltip.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsButtonTooltip;

  /// No description provided for @hideSettingsCategoriesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Hide the categories'**
  String get hideSettingsCategoriesTooltip;

  /// No description provided for @showSettingsCategoriesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Show the categories'**
  String get showSettingsCategoriesTooltip;

  /// No description provided for @allTabsTooltip.
  ///
  /// In en, this message translates to:
  /// **'All tabs'**
  String get allTabsTooltip;

  /// No description provided for @noMatchingTabs.
  ///
  /// In en, this message translates to:
  /// **'No matching tabs'**
  String get noMatchingTabs;

  /// No description provided for @closeTabTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeTabTooltip;

  /// No description provided for @fileTypeAll.
  ///
  /// In en, this message translates to:
  /// **'All files'**
  String get fileTypeAll;

  /// No description provided for @fileTypeSqlite.
  ///
  /// In en, this message translates to:
  /// **'SQLite databases'**
  String get fileTypeSqlite;

  /// File type in the open dialog for .accdb and .mdb files.
  ///
  /// In en, this message translates to:
  /// **'Microsoft Access databases'**
  String get fileTypeAccess;

  /// No description provided for @flatpakFolderNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'SQLite needs the folder of this file, and Flatpak does not let Rosebase open it. Allow the folder in a terminal and start Rosebase again: flatpak override --user --filesystem=<folder> dev.rosebase.rosebase'**
  String get flatpakFolderNotAllowed;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @editorCut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get editorCut;

  /// No description provided for @editorPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get editorPaste;

  /// No description provided for @editorUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get editorUndo;

  /// No description provided for @editorRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get editorRedo;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @renameDataSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename data source'**
  String get renameDataSourceTitle;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @addDataSourceTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add a data source'**
  String get addDataSourceTooltip;

  /// Menu item that adds a data source on a database server; driver is a product name such as PostgreSQL.
  ///
  /// In en, this message translates to:
  /// **'{driver}…'**
  String addServerSource(String driver);

  /// Menu item that adds a database file; driver is a product name such as SQLite.
  ///
  /// In en, this message translates to:
  /// **'{driver} file…'**
  String addFileSource(String driver);

  /// No description provided for @openSqliteFile.
  ///
  /// In en, this message translates to:
  /// **'Open a database file…'**
  String get openSqliteFile;

  /// No description provided for @treeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search database'**
  String get treeSearchHint;

  /// No description provided for @treeNoTables.
  ///
  /// In en, this message translates to:
  /// **'No tables'**
  String get treeNoTables;

  /// Folder of tables in the database tree; lower case where the language allows.
  ///
  /// In en, this message translates to:
  /// **'tables'**
  String get treeTables;

  /// Folder of views in the database tree.
  ///
  /// In en, this message translates to:
  /// **'views'**
  String get treeViews;

  /// Folder of functions and procedures in the database tree.
  ///
  /// In en, this message translates to:
  /// **'routines'**
  String get treeRoutines;

  /// Folder of a table's indexes in the database tree.
  ///
  /// In en, this message translates to:
  /// **'indexes'**
  String get treeIndexes;

  /// Shown after a column's type when the column does not accept NULL.
  ///
  /// In en, this message translates to:
  /// **'not null'**
  String get treeNotNull;

  /// Shown after an index's columns when the index is unique.
  ///
  /// In en, this message translates to:
  /// **'unique'**
  String get treeUniqueIndex;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @chooseSchemasTooltip.
  ///
  /// In en, this message translates to:
  /// **'Choose the schemas to show'**
  String get chooseSchemasTooltip;

  /// No description provided for @chooseDatabasesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Choose the databases to show'**
  String get chooseDatabasesTooltip;

  /// How many of a data source's schemas the tree shows.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {all}'**
  String shownOfAll(int shown, int all);

  /// No description provided for @actionOpenConsole.
  ///
  /// In en, this message translates to:
  /// **'Open console'**
  String get actionOpenConsole;

  /// No description provided for @actionRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get actionRefresh;

  /// No description provided for @actionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit…'**
  String get actionEdit;

  /// No description provided for @actionRename.
  ///
  /// In en, this message translates to:
  /// **'Rename…'**
  String get actionRename;

  /// No description provided for @actionRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get actionRemove;

  /// No description provided for @actionOpenData.
  ///
  /// In en, this message translates to:
  /// **'Open data'**
  String get actionOpenData;

  /// No description provided for @shownSchemas.
  ///
  /// In en, this message translates to:
  /// **'Shown schemas'**
  String get shownSchemas;

  /// No description provided for @allSchemas.
  ///
  /// In en, this message translates to:
  /// **'All schemas'**
  String get allSchemas;

  /// No description provided for @shownDatabases.
  ///
  /// In en, this message translates to:
  /// **'Shown databases'**
  String get shownDatabases;

  /// No description provided for @allDatabases.
  ///
  /// In en, this message translates to:
  /// **'All databases'**
  String get allDatabases;

  /// The connection dialog's required fields left empty, as a comma-separated list of their labels.
  ///
  /// In en, this message translates to:
  /// **'Fill in: {fields}'**
  String fillIn(String fields);

  /// No description provided for @connectedTo.
  ///
  /// In en, this message translates to:
  /// **'Connected · {driver} {version}'**
  String connectedTo(String driver, String version);

  /// No description provided for @keyringSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the password in the keyring: {error}'**
  String keyringSaveFailed(String error);

  /// No description provided for @editSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit {driver} source'**
  String editSourceTitle(String driver);

  /// No description provided for @newSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'New {driver} source'**
  String newSourceTitle(String driver);

  /// No description provided for @fieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get fieldName;

  /// No description provided for @fieldHost.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get fieldHost;

  /// No description provided for @fieldPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get fieldPort;

  /// No description provided for @fieldDatabase.
  ///
  /// In en, this message translates to:
  /// **'Database'**
  String get fieldDatabase;

  /// No description provided for @fieldUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get fieldUser;

  /// No description provided for @fieldPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get fieldPassword;

  /// No description provided for @fieldDefaultSchema.
  ///
  /// In en, this message translates to:
  /// **'Default schema'**
  String get fieldDefaultSchema;

  /// No description provided for @fieldTls.
  ///
  /// In en, this message translates to:
  /// **'TLS'**
  String get fieldTls;

  /// Hint of an empty Database field of a MariaDB source.
  ///
  /// In en, this message translates to:
  /// **'none: name tables with their database'**
  String get noDatabaseHint;

  /// Hint of the empty password field when editing: the saved password stays.
  ///
  /// In en, this message translates to:
  /// **'unchanged'**
  String get passwordUnchangedHint;

  /// No description provided for @passwordInKeyring.
  ///
  /// In en, this message translates to:
  /// **'The password is kept in the desktop keyring.'**
  String get passwordInKeyring;

  /// No description provided for @testConnection.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get testConnection;

  /// size is rows × columns, such as 1000 × 12.
  ///
  /// In en, this message translates to:
  /// **'Copied the first {size} cells of {rows} rows: the selection is larger than the copy limit'**
  String copiedTruncated(String size, int rows);

  /// size is rows × columns, such as 3 × 2.
  ///
  /// In en, this message translates to:
  /// **'Copied {size} cells'**
  String copiedCells(String size);

  /// No description provided for @connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get connecting;

  /// No description provided for @cannotOpen.
  ///
  /// In en, this message translates to:
  /// **'Cannot open {name}: {error}'**
  String cannotOpen(String name, String error);

  /// No description provided for @running.
  ///
  /// In en, this message translates to:
  /// **'Running…'**
  String get running;

  /// No description provided for @noResultSet.
  ///
  /// In en, this message translates to:
  /// **'The query returned no result set'**
  String get noResultSet;

  /// Shown in an empty result panel; shortcut is the Run command's, such as Ctrl+Enter.
  ///
  /// In en, this message translates to:
  /// **'Run a query with {shortcut}'**
  String runQueryHint(String shortcut);

  /// No description provided for @noRows.
  ///
  /// In en, this message translates to:
  /// **'No rows'**
  String get noRows;

  /// No description provided for @noRowsMatchFilter.
  ///
  /// In en, this message translates to:
  /// **'No rows match the filter'**
  String get noRowsMatchFilter;

  /// rows is count with its digits grouped.
  ///
  /// In en, this message translates to:
  /// **'{rows} {count, plural, =1{row} other{rows}}'**
  String rowCount(int count, String rows);

  /// rows is count with its digits grouped.
  ///
  /// In en, this message translates to:
  /// **'{rows} {count, plural, =1{row} other{rows}} affected'**
  String rowsAffected(int count, String rows);

  /// No description provided for @milliseconds.
  ///
  /// In en, this message translates to:
  /// **'{ms} ms'**
  String milliseconds(int ms);

  /// No description provided for @valuePanelTooltip.
  ///
  /// In en, this message translates to:
  /// **'Value panel (Shift+Enter)'**
  String get valuePanelTooltip;

  /// No description provided for @viewOptionsTooltip.
  ///
  /// In en, this message translates to:
  /// **'View options'**
  String get viewOptionsTooltip;

  /// No description provided for @viewTranspose.
  ///
  /// In en, this message translates to:
  /// **'Transpose'**
  String get viewTranspose;

  /// No description provided for @errorPosition.
  ///
  /// In en, this message translates to:
  /// **'line {line}, column {column}'**
  String errorPosition(int line, int column);

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @errorAt.
  ///
  /// In en, this message translates to:
  /// **'Error at {position}'**
  String errorAt(String position);

  /// No description provided for @cannotCount.
  ///
  /// In en, this message translates to:
  /// **'Cannot count: {error}'**
  String cannotCount(String error);

  /// No description provided for @fileTypeDelimited.
  ///
  /// In en, this message translates to:
  /// **'CSV and TSV files'**
  String get fileTypeDelimited;

  /// No description provided for @cannotRead.
  ///
  /// In en, this message translates to:
  /// **'Cannot read {path}: {reason}'**
  String cannotRead(String path, String reason);

  /// No description provided for @csvUnclosedQuote.
  ///
  /// In en, this message translates to:
  /// **'a quoted field is not closed'**
  String get csvUnclosedQuote;

  /// No description provided for @csvQuoteInUnquotedField.
  ///
  /// In en, this message translates to:
  /// **'a quote inside an unquoted field'**
  String get csvQuoteInUnquotedField;

  /// No description provided for @csvTextAfterQuotedField.
  ///
  /// In en, this message translates to:
  /// **'text after a quoted field'**
  String get csvTextAfterQuotedField;

  /// No description provided for @fileIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'{path} is empty'**
  String fileIsEmpty(String path);

  /// No description provided for @noSuchColumns.
  ///
  /// In en, this message translates to:
  /// **'No such columns in {table}: {columns}'**
  String noSuchColumns(String table, String columns);

  /// No description provided for @importFieldCountMismatch.
  ///
  /// In en, this message translates to:
  /// **'Row {row} has {fields} fields, the header {header}'**
  String importFieldCountMismatch(int row, int fields, int header);

  /// No description provided for @importedRows.
  ///
  /// In en, this message translates to:
  /// **'Added {count, plural, =1{1 row} other{{count} rows}}: submit them to write them to the table'**
  String importedRows(int count);

  /// No description provided for @submitBeforeSorting.
  ///
  /// In en, this message translates to:
  /// **'Submit or revert the changes to sort the rows'**
  String get submitBeforeSorting;

  /// No description provided for @zeroRows.
  ///
  /// In en, this message translates to:
  /// **'0 rows'**
  String get zeroRows;

  /// After the shown rows' range, such as 1-500, while the rows are counted.
  ///
  /// In en, this message translates to:
  /// **'of …'**
  String get ofCounting;

  /// After the shown rows' range, such as 1-500; total has its digits grouped.
  ///
  /// In en, this message translates to:
  /// **'of {total}'**
  String ofTotal(String total);

  /// After the shown rows' range when more rows follow; total has its digits grouped.
  ///
  /// In en, this message translates to:
  /// **'of {total}+'**
  String ofAtLeast(String total);

  /// No description provided for @changesNotWritten.
  ///
  /// In en, this message translates to:
  /// **'The changes were not written'**
  String get changesNotWritten;

  /// No description provided for @intervalMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String intervalMinutes(int minutes);

  /// No description provided for @intervalSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String intervalSeconds(int seconds);

  /// No description provided for @firstPage.
  ///
  /// In en, this message translates to:
  /// **'First page'**
  String get firstPage;

  /// No description provided for @previousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get previousPage;

  /// No description provided for @nextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get nextPage;

  /// No description provided for @lastPage.
  ///
  /// In en, this message translates to:
  /// **'Last page'**
  String get lastPage;

  /// No description provided for @pageSize.
  ///
  /// In en, this message translates to:
  /// **'Page size'**
  String get pageSize;

  /// No description provided for @countRows.
  ///
  /// In en, this message translates to:
  /// **'Count rows'**
  String get countRows;

  /// No description provided for @reloadTooltip.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get reloadTooltip;

  /// No description provided for @autoRefresh.
  ///
  /// In en, this message translates to:
  /// **'Auto-refresh'**
  String get autoRefresh;

  /// No description provided for @autoRefreshEvery.
  ///
  /// In en, this message translates to:
  /// **'Auto-refresh every {interval}'**
  String autoRefreshEvery(String interval);

  /// No description provided for @autoRefreshOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get autoRefreshOff;

  /// No description provided for @everyInterval.
  ///
  /// In en, this message translates to:
  /// **'Every {interval}'**
  String everyInterval(String interval);

  /// No description provided for @stopTooltip.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopTooltip;

  /// No description provided for @addRowTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add row'**
  String get addRowTooltip;

  /// No description provided for @deleteRowsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete or restore the selected rows'**
  String get deleteRowsTooltip;

  /// No description provided for @revertTooltip.
  ///
  /// In en, this message translates to:
  /// **'Revert the changes'**
  String get revertTooltip;

  /// No description provided for @previewChangesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Preview the changes'**
  String get previewChangesTooltip;

  /// The panel of a table tab with the statements that write its pending changes.
  ///
  /// In en, this message translates to:
  /// **'Changes'**
  String get tablePanelChanges;

  /// A console tab for queries on a table, taken from its history.
  ///
  /// In en, this message translates to:
  /// **'{table} console'**
  String queryConsoleTitle(String table);

  /// Button in a table's history that puts the chosen query into the table's console.
  ///
  /// In en, this message translates to:
  /// **'To console'**
  String get toConsole;

  /// No description provided for @toConsoleTooltip.
  ///
  /// In en, this message translates to:
  /// **'Adds the query at the end of the table\'s console'**
  String get toConsoleTooltip;

  /// No description provided for @submitTooltip.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submitTooltip;

  /// Transaction mode: every submit commits at once. Tx is short for transaction.
  ///
  /// In en, this message translates to:
  /// **'Tx: Auto'**
  String get transactionAuto;

  /// Transaction mode: submits stay in an open transaction until Commit or Rollback.
  ///
  /// In en, this message translates to:
  /// **'Tx: Manual'**
  String get transactionManual;

  /// No description provided for @commit.
  ///
  /// In en, this message translates to:
  /// **'Commit'**
  String get commit;

  /// No description provided for @rollback.
  ///
  /// In en, this message translates to:
  /// **'Rollback'**
  String get rollback;

  /// No description provided for @importTooltip.
  ///
  /// In en, this message translates to:
  /// **'Import rows from a CSV or TSV file'**
  String get importTooltip;

  /// No description provided for @blockedDefinitionLoading.
  ///
  /// In en, this message translates to:
  /// **'Reading the table definition…'**
  String get blockedDefinitionLoading;

  /// No description provided for @blockedDefinitionUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Cannot read the table definition: {error}'**
  String blockedDefinitionUnreadable(String error);

  /// No description provided for @blockedNoPrimaryKey.
  ///
  /// In en, this message translates to:
  /// **'The table has no primary key and no column to find a row by, so editing is off.'**
  String get blockedNoPrimaryKey;

  /// No description provided for @rowsFoundByValues.
  ///
  /// In en, this message translates to:
  /// **'The table has no primary key: a row is found by all its values. A change that matches several identical rows is refused.'**
  String get rowsFoundByValues;

  /// No description provided for @blockedKeyColumnsMissing.
  ///
  /// In en, this message translates to:
  /// **'The result lacks the key column {columns}.'**
  String blockedKeyColumnsMissing(String columns);

  /// No description provided for @rowCountMismatch.
  ///
  /// In en, this message translates to:
  /// **'{statement}\nchanged {changed} rows instead of one, so nothing was written. The row may have changed since it was read: reload and try again.'**
  String rowCountMismatch(String statement, int changed);

  /// No description provided for @refusedNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get refusedNotConnected;

  /// No description provided for @refusedQueryRunning.
  ///
  /// In en, this message translates to:
  /// **'A query is running'**
  String get refusedQueryRunning;

  /// No description provided for @runStatementTooltip.
  ///
  /// In en, this message translates to:
  /// **'Run the statement at the caret'**
  String get runStatementTooltip;

  /// No description provided for @runAllTooltip.
  ///
  /// In en, this message translates to:
  /// **'Run all statements'**
  String get runAllTooltip;

  /// No description provided for @historyTooltip.
  ///
  /// In en, this message translates to:
  /// **'Query history'**
  String get historyTooltip;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No queries run on this data source yet'**
  String get historyEmpty;

  /// No description provided for @historyEmptyTab.
  ///
  /// In en, this message translates to:
  /// **'No queries run in this tab yet'**
  String get historyEmptyTab;

  /// No description provided for @nothingMatches.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches'**
  String get nothingMatches;

  /// Button that puts a query from the history into the editor.
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get insert;

  /// No description provided for @valueTitle.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get valueTitle;

  /// No description provided for @recordTitle.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get recordTitle;

  /// No description provided for @openInValueTab.
  ///
  /// In en, this message translates to:
  /// **'Open in the Value tab'**
  String get openInValueTab;

  /// No description provided for @selectCell.
  ///
  /// In en, this message translates to:
  /// **'Select a cell'**
  String get selectCell;

  /// type is a column type such as int8 or text.
  ///
  /// In en, this message translates to:
  /// **'{type} · row {row}'**
  String valueSubtitle(String type, int row);

  /// No description provided for @characterCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 character} other{{count} characters}}'**
  String characterCount(int count);

  /// No description provided for @showingFirst.
  ///
  /// In en, this message translates to:
  /// **'showing the first {count}'**
  String showingFirst(int count);

  /// No description provided for @formatJson.
  ///
  /// In en, this message translates to:
  /// **'Format JSON'**
  String get formatJson;

  /// Shows a JSON value as it is stored, unformatted.
  ///
  /// In en, this message translates to:
  /// **'Raw'**
  String get rawValue;

  /// No description provided for @cannotSave.
  ///
  /// In en, this message translates to:
  /// **'Cannot save: {reason}'**
  String cannotSave(String reason);

  /// No description provided for @overwriteTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace {name}?'**
  String overwriteTitle(String name);

  /// No description provided for @overwriteWarning.
  ///
  /// In en, this message translates to:
  /// **'The file already exists. Its content will be lost.'**
  String get overwriteWarning;

  /// No description provided for @actionReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get actionReplace;

  /// No description provided for @savedRows.
  ///
  /// In en, this message translates to:
  /// **'Saved {count, plural, =1{1 row} other{{count} rows}} to {path}'**
  String savedRows(int count, String path);

  /// No description provided for @export.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get export;

  /// No description provided for @exportSqlInserts.
  ///
  /// In en, this message translates to:
  /// **'SQL INSERT statements'**
  String get exportSqlInserts;

  /// No description provided for @pickerToggleTooltip.
  ///
  /// In en, this message translates to:
  /// **'Show or hide the picker (Alt+Down)'**
  String get pickerToggleTooltip;

  /// No description provided for @pickerNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get pickerNow;

  /// No description provided for @pickerToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get pickerToday;

  /// No description provided for @pickerCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close the picker and type the value (Esc)'**
  String get pickerCloseTooltip;

  /// No description provided for @previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @previousYear.
  ///
  /// In en, this message translates to:
  /// **'Previous year'**
  String get previousYear;

  /// No description provided for @nextYear.
  ///
  /// In en, this message translates to:
  /// **'Next year'**
  String get nextYear;

  /// No description provided for @earlierYears.
  ///
  /// In en, this message translates to:
  /// **'Earlier years'**
  String get earlierYears;

  /// No description provided for @laterYears.
  ///
  /// In en, this message translates to:
  /// **'Later years'**
  String get laterYears;

  /// No description provided for @chooseMonth.
  ///
  /// In en, this message translates to:
  /// **'Choose a month'**
  String get chooseMonth;

  /// No description provided for @chooseYear.
  ///
  /// In en, this message translates to:
  /// **'Choose a year'**
  String get chooseYear;

  /// No description provided for @settingsTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTabTitle;

  /// Why the password was not saved: the user closed the desktop keyring's unlock prompt.
  ///
  /// In en, this message translates to:
  /// **'the keyring prompt was dismissed'**
  String get keyringDismissed;

  /// Shown next to the schema a data source uses by default.
  ///
  /// In en, this message translates to:
  /// **'default'**
  String get defaultSchemaTag;

  /// Shown next to a monospace font in the font list; short for monospace.
  ///
  /// In en, this message translates to:
  /// **'mono'**
  String get monospaceTag;

  /// Settings category with the keyboard shortcuts of the commands.
  ///
  /// In en, this message translates to:
  /// **'Keymap'**
  String get settingsCategoryKeymap;

  /// Comma-separated search words that find every command of the keymap.
  ///
  /// In en, this message translates to:
  /// **'shortcut, keyboard shortcut, hotkey, key binding, keys'**
  String get keymapKeywords;

  /// A tooltip with the shortcut of its command, such as Ctrl+Enter; shortcuts are the same in every language.
  ///
  /// In en, this message translates to:
  /// **'{action} ({shortcut})'**
  String actionWithShortcut(String action, String shortcut);

  /// Shown in an empty result panel when the Run command has no shortcut; ▶ is the run button.
  ///
  /// In en, this message translates to:
  /// **'Run a query with the ▶ button'**
  String get runQueryHintNoShortcut;

  /// In the keymap, a command without any shortcut.
  ///
  /// In en, this message translates to:
  /// **'No shortcut'**
  String get noShortcut;

  /// No description provided for @addShortcutTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add a shortcut'**
  String get addShortcutTooltip;

  /// No description provided for @removeShortcutTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove {shortcut}'**
  String removeShortcutTooltip(String shortcut);

  /// No description provided for @resetShortcutsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Restore the default shortcuts'**
  String get resetShortcutsTooltip;

  /// While the keymap listens for the keys of a new shortcut.
  ///
  /// In en, this message translates to:
  /// **'Press a shortcut…'**
  String get pressShortcut;

  /// A key pressed alone that would type text, such as A; the modifiers are Ctrl, Alt and Super, or their signs on a Mac's keyboard.
  ///
  /// In en, this message translates to:
  /// **'{shortcut} needs {control}, {alt} or {meta}'**
  String shortcutNeedsModifier(
    String shortcut,
    String control,
    String alt,
    String meta,
  );

  /// The shortcut pressed belongs to another command; command is its title.
  ///
  /// In en, this message translates to:
  /// **'{shortcut} is already bound to “{command}”.'**
  String shortcutTaken(String shortcut, String command);

  /// Button that takes the shortcut from the other command and gives it to this one.
  ///
  /// In en, this message translates to:
  /// **'Reassign'**
  String get reassignShortcut;

  /// No description provided for @findByShortcutTooltip.
  ///
  /// In en, this message translates to:
  /// **'Find an action by its shortcut'**
  String get findByShortcutTooltip;

  /// No description provided for @shortcutNotBound.
  ///
  /// In en, this message translates to:
  /// **'No action is bound to {shortcut}'**
  String shortcutNotBound(String shortcut);

  /// No description provided for @commandOpenFileTitle.
  ///
  /// In en, this message translates to:
  /// **'Open file'**
  String get commandOpenFileTitle;

  /// Keymap: what the command does.
  ///
  /// In en, this message translates to:
  /// **'Asks for a database file to add as a data source, or a SQL file to edit in a console.'**
  String get commandOpenFileDescription;

  /// No description provided for @commandGlobalSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search everywhere'**
  String get commandGlobalSearchTitle;

  /// No description provided for @commandGlobalSearchDescription.
  ///
  /// In en, this message translates to:
  /// **'Finds data sources, the tables and columns already read, open tabs and settings.'**
  String get commandGlobalSearchDescription;

  /// No description provided for @commandNewConsoleTitle.
  ///
  /// In en, this message translates to:
  /// **'New console'**
  String get commandNewConsoleTitle;

  /// No description provided for @commandNewConsoleDescription.
  ///
  /// In en, this message translates to:
  /// **'Opens a console on the data source of the current tab.'**
  String get commandNewConsoleDescription;

  /// No description provided for @commandSaveFileTitle.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commandSaveFileTitle;

  /// No description provided for @commandSaveFileDescription.
  ///
  /// In en, this message translates to:
  /// **'Saves the console\'s text to its SQL file, or asks where to save it.'**
  String get commandSaveFileDescription;

  /// No description provided for @commandSaveFileAsTitle.
  ///
  /// In en, this message translates to:
  /// **'Save as'**
  String get commandSaveFileAsTitle;

  /// No description provided for @commandSaveFileAsDescription.
  ///
  /// In en, this message translates to:
  /// **'Saves the console\'s text to a new SQL file, which the console edits from then on.'**
  String get commandSaveFileAsDescription;

  /// No description provided for @fileTypeSql.
  ///
  /// In en, this message translates to:
  /// **'SQL files'**
  String get fileTypeSql;

  /// No description provided for @unsavedChanges.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get unsavedChanges;

  /// No description provided for @closeUnsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Close without saving?'**
  String get closeUnsavedTitle;

  /// No description provided for @closeUnsavedWarning.
  ///
  /// In en, this message translates to:
  /// **'The changes not saved to these files are lost:'**
  String get closeUnsavedWarning;

  /// No description provided for @sqlFileNeedsSource.
  ///
  /// In en, this message translates to:
  /// **'Add a data source first: a SQL file opens in a console on one.'**
  String get sqlFileNeedsSource;

  /// No description provided for @dropFilesHint.
  ///
  /// In en, this message translates to:
  /// **'Drop a SQL file or a database file to open it'**
  String get dropFilesHint;

  /// No description provided for @commandCloseTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Close tab'**
  String get commandCloseTabTitle;

  /// No description provided for @commandCloseTabDescription.
  ///
  /// In en, this message translates to:
  /// **'Closes the current tab.'**
  String get commandCloseTabDescription;

  /// No description provided for @commandNextTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Next tab'**
  String get commandNextTabTitle;

  /// No description provided for @commandNextTabDescription.
  ///
  /// In en, this message translates to:
  /// **'Switches to the next tab.'**
  String get commandNextTabDescription;

  /// No description provided for @commandPreviousTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Previous tab'**
  String get commandPreviousTabTitle;

  /// No description provided for @commandPreviousTabDescription.
  ///
  /// In en, this message translates to:
  /// **'Switches to the previous tab.'**
  String get commandPreviousTabDescription;

  /// No description provided for @commandRunQueryTitle.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get commandRunQueryTitle;

  /// No description provided for @commandRunQueryDescription.
  ///
  /// In en, this message translates to:
  /// **'Runs the statement at the caret. In a table tab, submits the pending changes or reloads the rows.'**
  String get commandRunQueryDescription;

  /// No description provided for @commandRunScriptTitle.
  ///
  /// In en, this message translates to:
  /// **'Run all'**
  String get commandRunScriptTitle;

  /// No description provided for @commandRunScriptDescription.
  ///
  /// In en, this message translates to:
  /// **'Runs every statement in the console.'**
  String get commandRunScriptDescription;

  /// No description provided for @commandStopQueryTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get commandStopQueryTitle;

  /// No description provided for @commandStopQueryDescription.
  ///
  /// In en, this message translates to:
  /// **'Stops the running query.'**
  String get commandStopQueryDescription;

  /// No description provided for @commandOpenHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Query history'**
  String get commandOpenHistoryTitle;

  /// No description provided for @commandOpenHistoryDescription.
  ///
  /// In en, this message translates to:
  /// **'Shows the queries run in the console.'**
  String get commandOpenHistoryDescription;

  /// No description provided for @commandRefreshSchemaTitle.
  ///
  /// In en, this message translates to:
  /// **'Refresh database tree'**
  String get commandRefreshSchemaTitle;

  /// No description provided for @commandRefreshSchemaDescription.
  ///
  /// In en, this message translates to:
  /// **'Reloads the tree of the current tab\'s data source.'**
  String get commandRefreshSchemaDescription;

  /// No description provided for @commandToggleSoftWrapTitle.
  ///
  /// In en, this message translates to:
  /// **'Toggle line wrapping'**
  String get commandToggleSoftWrapTitle;

  /// No description provided for @commandToggleSoftWrapDescription.
  ///
  /// In en, this message translates to:
  /// **'Wraps the SQL editor\'s long lines, or has it scroll sideways.'**
  String get commandToggleSoftWrapDescription;

  /// No description provided for @commandFormatSqlTitle.
  ///
  /// In en, this message translates to:
  /// **'Format SQL'**
  String get commandFormatSqlTitle;

  /// No description provided for @commandFormatSqlDescription.
  ///
  /// In en, this message translates to:
  /// **'Lays out the selection, or the console\'s whole text, for reading: clauses on lines of their own, lists one item a line.'**
  String get commandFormatSqlDescription;

  /// No description provided for @commandCompactSqlTitle.
  ///
  /// In en, this message translates to:
  /// **'Compact SQL'**
  String get commandCompactSqlTitle;

  /// No description provided for @commandCompactSqlDescription.
  ///
  /// In en, this message translates to:
  /// **'Puts each statement of the selection, or of the console\'s whole text, on one line.'**
  String get commandCompactSqlDescription;

  /// No description provided for @commandExplainPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Explain plan'**
  String get commandExplainPlanTitle;

  /// No description provided for @commandExplainPlanDescription.
  ///
  /// In en, this message translates to:
  /// **'Shows how the database would run the selection, or the statement at the caret.'**
  String get commandExplainPlanDescription;

  /// No description provided for @consoleNoDatabaseWarning.
  ///
  /// In en, this message translates to:
  /// **'Unqualified table names won\'t resolve'**
  String get consoleNoDatabaseWarning;

  /// No description provided for @runThisStatement.
  ///
  /// In en, this message translates to:
  /// **'Run this statement'**
  String get runThisStatement;

  /// No description provided for @editorLineColumn.
  ///
  /// In en, this message translates to:
  /// **'Ln {line}, Col {column}'**
  String editorLineColumn(int line, int column);

  /// No description provided for @editorStatementOf.
  ///
  /// In en, this message translates to:
  /// **'Statement {index} of {count} · {kind}'**
  String editorStatementOf(int index, int count, String kind);

  /// No description provided for @commandOpenSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get commandOpenSettingsTitle;

  /// No description provided for @commandOpenSettingsDescription.
  ///
  /// In en, this message translates to:
  /// **'Opens the settings.'**
  String get commandOpenSettingsDescription;

  /// No description provided for @commandNextBlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Next block'**
  String get commandNextBlockTitle;

  /// No description provided for @commandNextBlockDescription.
  ///
  /// In en, this message translates to:
  /// **'Gives the keyboard to the next part of the window: the database tree, the tabs, the toolbar, the editor, the grid.'**
  String get commandNextBlockDescription;

  /// No description provided for @commandPreviousBlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Previous block'**
  String get commandPreviousBlockTitle;

  /// No description provided for @commandPreviousBlockDescription.
  ///
  /// In en, this message translates to:
  /// **'Gives the keyboard to the previous part of the window.'**
  String get commandPreviousBlockDescription;

  /// No description provided for @commandGoToExplorerTitle.
  ///
  /// In en, this message translates to:
  /// **'Go to the database tree'**
  String get commandGoToExplorerTitle;

  /// No description provided for @commandGoToExplorerDescription.
  ///
  /// In en, this message translates to:
  /// **'Gives the keyboard to the database tree, showing it if it is hidden.'**
  String get commandGoToExplorerDescription;

  /// No description provided for @commandGoToTabsTitle.
  ///
  /// In en, this message translates to:
  /// **'Go to the tabs'**
  String get commandGoToTabsTitle;

  /// No description provided for @commandGoToTabsDescription.
  ///
  /// In en, this message translates to:
  /// **'Gives the keyboard to the tab list: arrows switch tabs, typing searches them, Enter goes into the tab.'**
  String get commandGoToTabsDescription;

  /// No description provided for @commandGoToToolbarTitle.
  ///
  /// In en, this message translates to:
  /// **'Go to the toolbar'**
  String get commandGoToToolbarTitle;

  /// No description provided for @commandGoToToolbarDescription.
  ///
  /// In en, this message translates to:
  /// **'Gives the keyboard to the first button over the tab\'s content; Tab moves on through the buttons.'**
  String get commandGoToToolbarDescription;

  /// No description provided for @commandGoToEditorTitle.
  ///
  /// In en, this message translates to:
  /// **'Go to the editor'**
  String get commandGoToEditorTitle;

  /// No description provided for @commandGoToEditorDescription.
  ///
  /// In en, this message translates to:
  /// **'Gives the keyboard to the console\'s SQL editor, or to a table\'s filter.'**
  String get commandGoToEditorDescription;

  /// No description provided for @commandGoToGridTitle.
  ///
  /// In en, this message translates to:
  /// **'Go to the grid'**
  String get commandGoToGridTitle;

  /// No description provided for @commandGoToGridDescription.
  ///
  /// In en, this message translates to:
  /// **'Gives the keyboard to the grid of rows.'**
  String get commandGoToGridDescription;

  /// No description provided for @commandZoomInTitle.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get commandZoomInTitle;

  /// No description provided for @commandZoomInDescription.
  ///
  /// In en, this message translates to:
  /// **'Makes the whole interface larger.'**
  String get commandZoomInDescription;

  /// No description provided for @commandZoomOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get commandZoomOutTitle;

  /// No description provided for @commandZoomOutDescription.
  ///
  /// In en, this message translates to:
  /// **'Makes the whole interface smaller.'**
  String get commandZoomOutDescription;

  /// No description provided for @commandZoomResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset zoom'**
  String get commandZoomResetTitle;

  /// No description provided for @commandZoomResetDescription.
  ///
  /// In en, this message translates to:
  /// **'Shows the interface at 100%.'**
  String get commandZoomResetDescription;

  /// No description provided for @commandShowContextMenuTitle.
  ///
  /// In en, this message translates to:
  /// **'Show context menu'**
  String get commandShowContextMenuTitle;

  /// No description provided for @commandShowContextMenuDescription.
  ///
  /// In en, this message translates to:
  /// **'Opens the menu of the selected item, as a right click on it does.'**
  String get commandShowContextMenuDescription;

  /// No description provided for @commandAddRowTitle.
  ///
  /// In en, this message translates to:
  /// **'Add row'**
  String get commandAddRowTitle;

  /// No description provided for @commandAddRowDescription.
  ///
  /// In en, this message translates to:
  /// **'Adds a row to the table being edited.'**
  String get commandAddRowDescription;

  /// No description provided for @commandDeleteRowsTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete rows'**
  String get commandDeleteRowsTitle;

  /// No description provided for @commandDeleteRowsDescription.
  ///
  /// In en, this message translates to:
  /// **'Marks the selected rows for deletion, or restores them.'**
  String get commandDeleteRowsDescription;

  /// No description provided for @commandSetNullTitle.
  ///
  /// In en, this message translates to:
  /// **'Set NULL'**
  String get commandSetNullTitle;

  /// No description provided for @commandSetNullDescription.
  ///
  /// In en, this message translates to:
  /// **'Sets the selected cells to NULL.'**
  String get commandSetNullDescription;

  /// No description provided for @commandRevertChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Revert changes'**
  String get commandRevertChangesTitle;

  /// No description provided for @commandRevertChangesDescription.
  ///
  /// In en, this message translates to:
  /// **'Drops the pending changes of the table.'**
  String get commandRevertChangesDescription;

  /// No description provided for @commandSelectAllCellsTitle.
  ///
  /// In en, this message translates to:
  /// **'Select all cells'**
  String get commandSelectAllCellsTitle;

  /// No description provided for @commandSelectAllCellsDescription.
  ///
  /// In en, this message translates to:
  /// **'Selects every row and column of the grid.'**
  String get commandSelectAllCellsDescription;

  /// No description provided for @commandCopyCellsTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy cells'**
  String get commandCopyCellsTitle;

  /// No description provided for @commandCopyCellsDescription.
  ///
  /// In en, this message translates to:
  /// **'Copies the selected cells, tab-separated.'**
  String get commandCopyCellsDescription;

  /// No description provided for @commandEditCellTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit cell'**
  String get commandEditCellTitle;

  /// No description provided for @commandEditCellDescription.
  ///
  /// In en, this message translates to:
  /// **'Opens the editor on the focused cell.'**
  String get commandEditCellDescription;

  /// Grid cell menu: a submenu of formats to copy the selected cells in.
  ///
  /// In en, this message translates to:
  /// **'Copy as'**
  String get cellMenuCopyAs;

  /// Grid cell menu: a submenu of conditions on the cell's value added to the rows' filter.
  ///
  /// In en, this message translates to:
  /// **'Filter by value'**
  String get cellMenuFilter;

  /// Grid cell menu: gives the selected cells the values saved in the database back.
  ///
  /// In en, this message translates to:
  /// **'Revert values'**
  String get cellMenuRevertValues;

  /// Grid cell menu: opens the cell's value in the side panel.
  ///
  /// In en, this message translates to:
  /// **'Show value'**
  String get cellMenuShowValue;

  /// Grid cell menu: adds a copy of each selected row as a new row.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Duplicate row} other{Duplicate {count} rows}}'**
  String cellMenuDuplicateRows(int count);

  /// Grid cell menu: marks the selected rows for deletion.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete row} other{Delete {count} rows}}'**
  String cellMenuDeleteRows(int count);

  /// Grid cell menu: takes the deletion mark off the selected rows.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Restore row} other{Restore {count} rows}}'**
  String cellMenuRestoreRows(int count);

  /// Table toolbar: a button listing the table's columns; choosing one scrolls the grid to it.
  ///
  /// In en, this message translates to:
  /// **'Go to column'**
  String get columnListTooltip;

  /// No description provided for @columnListSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search columns'**
  String get columnListSearchHint;

  /// Table toolbar's column list: the column is (part of) the primary key.
  ///
  /// In en, this message translates to:
  /// **'primary key'**
  String get columnListPrimaryKey;

  /// Hint of the global search's field: what it searches.
  ///
  /// In en, this message translates to:
  /// **'Data sources, tables, columns, tabs, settings'**
  String get globalSearchHint;

  /// No description provided for @globalSearchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Type to search. Tab changes the category.'**
  String get globalSearchPrompt;

  /// No description provided for @nothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get nothingFound;

  /// Global search: the data sources whose schemas have not been read, so their tables and columns were not searched; the search never connects by itself.
  ///
  /// In en, this message translates to:
  /// **'Not searched: {sources}. Their tables and columns are found once their schemas have been read, for example by opening them in the database tree.'**
  String globalSearchNotSearched(String sources);

  /// No description provided for @searchCategoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get searchCategoryAll;

  /// No description provided for @searchCategoryDataSources.
  ///
  /// In en, this message translates to:
  /// **'Data sources'**
  String get searchCategoryDataSources;

  /// No description provided for @searchCategoryTables.
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get searchCategoryTables;

  /// No description provided for @searchCategoryColumns.
  ///
  /// In en, this message translates to:
  /// **'Columns'**
  String get searchCategoryColumns;

  /// No description provided for @searchCategoryTabs.
  ///
  /// In en, this message translates to:
  /// **'Open tabs'**
  String get searchCategoryTabs;

  /// No description provided for @searchCategorySettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get searchCategorySettings;

  /// The tab under a console's editor that shows the result of its query.
  ///
  /// In en, this message translates to:
  /// **'Database Output'**
  String get consoleOutputTab;

  /// The tab under a console's editor that lists the queries run.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get consoleHistoryTab;

  /// No description provided for @historyRunAgain.
  ///
  /// In en, this message translates to:
  /// **'Run again'**
  String get historyRunAgain;

  /// No description provided for @consoleMessagesTab.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get consoleMessagesTab;

  /// No description provided for @consoleOutputTitle.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get consoleOutputTitle;

  /// No description provided for @consoleMaximizeOutput.
  ///
  /// In en, this message translates to:
  /// **'Maximize the output'**
  String get consoleMaximizeOutput;

  /// No description provided for @consoleRestoreOutput.
  ///
  /// In en, this message translates to:
  /// **'Restore the output'**
  String get consoleRestoreOutput;

  /// No description provided for @consoleSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 statement} other{{count} statements}} · {ms} ms'**
  String consoleSummary(int count, int ms);

  /// No description provided for @consoleSummaryErrors.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 error} other{{count} errors}}'**
  String consoleSummaryErrors(int count);

  /// No description provided for @consoleRowsMeta.
  ///
  /// In en, this message translates to:
  /// **'{rows} {count, plural, =1{row} other{rows}}'**
  String consoleRowsMeta(int count, String rows);

  /// No description provided for @consoleRowsCutMeta.
  ///
  /// In en, this message translates to:
  /// **'first {rows} {count, plural, =1{row} other{rows}}'**
  String consoleRowsCutMeta(int count, String rows);

  /// No description provided for @consoleErrorMeta.
  ///
  /// In en, this message translates to:
  /// **'error'**
  String get consoleErrorMeta;

  /// No description provided for @consoleRowsChanged.
  ///
  /// In en, this message translates to:
  /// **'{rows} {count, plural, =1{row changed} other{rows changed}}'**
  String consoleRowsChanged(int count, String rows);

  /// No description provided for @consoleErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get consoleErrorTitle;

  /// No description provided for @consoleErrorCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Error {code}'**
  String consoleErrorCodeTitle(String code);

  /// No description provided for @consoleErrorWhere.
  ///
  /// In en, this message translates to:
  /// **'Statement {index}, line {line}.'**
  String consoleErrorWhere(int index, int line);

  /// No description provided for @consoleErrorBefore.
  ///
  /// In en, this message translates to:
  /// **'The statements before it ran.'**
  String get consoleErrorBefore;

  /// No description provided for @consoleGoToLine.
  ///
  /// In en, this message translates to:
  /// **'Go to line {line}'**
  String consoleGoToLine(int line);

  /// No description provided for @consoleCopyError.
  ///
  /// In en, this message translates to:
  /// **'Copy error'**
  String get consoleCopyError;

  /// No description provided for @consoleNoMessages.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get consoleNoMessages;

  /// No description provided for @consoleHintRun.
  ///
  /// In en, this message translates to:
  /// **'run the statement at the caret'**
  String get consoleHintRun;

  /// No description provided for @consoleHintRunAll.
  ///
  /// In en, this message translates to:
  /// **'run the whole script'**
  String get consoleHintRunAll;

  /// No description provided for @consoleHintExplain.
  ///
  /// In en, this message translates to:
  /// **'show its plan'**
  String get consoleHintExplain;

  /// No description provided for @consoleHintGutterRuns.
  ///
  /// In en, this message translates to:
  /// **'in the gutter runs one statement'**
  String get consoleHintGutterRuns;

  /// No description provided for @commandToggleOutputTitle.
  ///
  /// In en, this message translates to:
  /// **'Toggle output'**
  String get commandToggleOutputTitle;

  /// No description provided for @commandToggleOutputDescription.
  ///
  /// In en, this message translates to:
  /// **'Hides the output under a console\'s editor, or shows it again.'**
  String get commandToggleOutputDescription;

  /// No description provided for @consoleCutNote.
  ///
  /// In en, this message translates to:
  /// **'The statements after it ran, so only its first page of rows was fetched: run it alone for the rest.'**
  String get consoleCutNote;

  /// No description provided for @consoleHideResults.
  ///
  /// In en, this message translates to:
  /// **'Hide the results'**
  String get consoleHideResults;

  /// No description provided for @consoleShowResults.
  ///
  /// In en, this message translates to:
  /// **'Show the results'**
  String get consoleShowResults;

  /// History lists the queries run in its tab.
  ///
  /// In en, this message translates to:
  /// **'This tab'**
  String get historyScopeTab;

  /// History lists the queries run on the console's data source, in any console.
  ///
  /// In en, this message translates to:
  /// **'Whole data source'**
  String get historyScopeDataSource;

  /// No description provided for @historyScopeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Which queries to list'**
  String get historyScopeTooltip;

  /// A column header menu item: copies the column name.
  ///
  /// In en, this message translates to:
  /// **'Copy Column Name'**
  String get columnMenuCopyName;

  /// A column header menu item: keeps the column at the left while the grid scrolls sideways.
  ///
  /// In en, this message translates to:
  /// **'Pin Column'**
  String get columnMenuPin;

  /// A column header menu item for a pinned column.
  ///
  /// In en, this message translates to:
  /// **'Unpin Column'**
  String get columnMenuUnpin;

  /// A column header menu item: pins every column from the first to this one.
  ///
  /// In en, this message translates to:
  /// **'Pin Columns Up to Here'**
  String get columnMenuPinUpTo;

  /// A column header menu item: unpins every pinned column.
  ///
  /// In en, this message translates to:
  /// **'Unpin All Columns'**
  String get columnMenuUnpinAll;

  /// A column header menu item.
  ///
  /// In en, this message translates to:
  /// **'Hide Column'**
  String get columnMenuHide;

  /// A column header menu item: hides every column but this one.
  ///
  /// In en, this message translates to:
  /// **'Hide Other Columns'**
  String get columnMenuHideOthers;

  /// A column header menu item: shows the hidden columns again.
  ///
  /// In en, this message translates to:
  /// **'Show All Columns'**
  String get columnMenuShowAll;

  /// A column header menu item: makes every column fit the grid width.
  ///
  /// In en, this message translates to:
  /// **'Fit Columns to Window'**
  String get columnMenuFitToWindow;

  /// A column header menu item: fits every column to its content again.
  ///
  /// In en, this message translates to:
  /// **'Reset Column Widths'**
  String get columnMenuResetWidths;

  /// A column header menu item: sorts on the column, ascending.
  ///
  /// In en, this message translates to:
  /// **'ORDER BY Ascending'**
  String get columnMenuSortAscending;

  /// A column header menu item: sorts on the column, descending.
  ///
  /// In en, this message translates to:
  /// **'ORDER BY Descending'**
  String get columnMenuSortDescending;

  /// A tab menu item: closes the tab.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get tabMenuClose;

  /// A tab menu item: closes every tab but this one and the pinned ones.
  ///
  /// In en, this message translates to:
  /// **'Close Other Tabs'**
  String get tabMenuCloseOthers;

  /// A tab menu item: closes every tab but the pinned ones.
  ///
  /// In en, this message translates to:
  /// **'Close All Tabs'**
  String get tabMenuCloseAll;

  /// A tab menu item when the tabs are in a column: closes the tabs under this one, but the pinned ones.
  ///
  /// In en, this message translates to:
  /// **'Close Tabs Below'**
  String get tabMenuCloseBelow;

  /// A tab menu item when the tabs are in a row: closes the tabs after this one, but the pinned ones.
  ///
  /// In en, this message translates to:
  /// **'Close Tabs to the Right'**
  String get tabMenuCloseRight;

  /// A tab menu item: copies the name of the tab's table, or of its data source.
  ///
  /// In en, this message translates to:
  /// **'Copy Reference'**
  String get tabMenuCopyReference;

  /// A tab menu item: keeps the tab first and without a close button.
  ///
  /// In en, this message translates to:
  /// **'Pin Tab'**
  String get tabMenuPin;

  /// A tab menu item for a pinned tab.
  ///
  /// In en, this message translates to:
  /// **'Unpin Tab'**
  String get tabMenuUnpin;

  /// A tab menu item: opens the last closed tab again.
  ///
  /// In en, this message translates to:
  /// **'Reopen Closed Tab'**
  String get tabMenuReopenClosed;

  /// A tab menu item: saves the tab's rows in a file.
  ///
  /// In en, this message translates to:
  /// **'Export Data to File'**
  String get tabMenuExport;

  /// The tooltip of a pinned tab's pin button, which unpins it.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get unpinTabTooltip;

  /// No description provided for @commandReopenClosedTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Reopen closed tab'**
  String get commandReopenClosedTabTitle;

  /// No description provided for @commandReopenClosedTabDescription.
  ///
  /// In en, this message translates to:
  /// **'Opens the last closed tab again.'**
  String get commandReopenClosedTabDescription;

  /// A tab menu item for a pinned tab: unpins every tab.
  ///
  /// In en, this message translates to:
  /// **'Unpin All Tabs'**
  String get tabMenuUnpinAll;

  /// Context menu item of a table in the database tree: opens the table's structure editor.
  ///
  /// In en, this message translates to:
  /// **'Modify Table…'**
  String get actionModifyTable;

  /// Context menu item of a column in the database tree: opens the table's structure editor at the column.
  ///
  /// In en, this message translates to:
  /// **'Modify Column…'**
  String get actionModifyColumn;

  /// Context menu item of an index in the database tree: opens the table's structure editor at the index.
  ///
  /// In en, this message translates to:
  /// **'Modify Index…'**
  String get actionModifyIndex;

  /// Context menu item of a table or a column in the database tree: opens a submenu of what can be added to the table (Column, Key, Index…).
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get actionNew;

  /// Context menu item of a column or an index in the database tree: opens the table's structure editor with it removed, for the user to run.
  ///
  /// In en, this message translates to:
  /// **'Drop…'**
  String get actionDrop;

  /// Context menu item of a schema or an index in the database tree.
  ///
  /// In en, this message translates to:
  /// **'Copy Name'**
  String get actionCopyName;

  /// Item of the Copy submenu in the database tree: the name with its schema and table, quoted for SQL.
  ///
  /// In en, this message translates to:
  /// **'Qualified Name'**
  String get copyQualifiedName;

  /// Context menu item of a table in the database tree: asks to delete all its rows.
  ///
  /// In en, this message translates to:
  /// **'Truncate…'**
  String get actionTruncate;

  /// No description provided for @dropTableTitle.
  ///
  /// In en, this message translates to:
  /// **'Drop table {name}?'**
  String dropTableTitle(String name);

  /// No description provided for @dropViewTitle.
  ///
  /// In en, this message translates to:
  /// **'Drop view {name}?'**
  String dropViewTitle(String name);

  /// No description provided for @truncateTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all rows of {name}?'**
  String truncateTitle(String name);

  /// No description provided for @dropTableWarning.
  ///
  /// In en, this message translates to:
  /// **'The table is deleted with all its rows, and its tabs are closed. This cannot be undone.'**
  String get dropTableWarning;

  /// No description provided for @dropViewWarning.
  ///
  /// In en, this message translates to:
  /// **'The view is deleted, and its tabs are closed. This cannot be undone.'**
  String get dropViewWarning;

  /// No description provided for @truncateWarning.
  ///
  /// In en, this message translates to:
  /// **'The table stays, all its rows are deleted. This cannot be undone.'**
  String get truncateWarning;

  /// Checkbox that adds CASCADE to a DROP statement.
  ///
  /// In en, this message translates to:
  /// **'CASCADE: also drop everything that depends on it, such as views and foreign keys'**
  String get dropCascade;

  /// Checkbox that adds CASCADE to a TRUNCATE statement.
  ///
  /// In en, this message translates to:
  /// **'CASCADE: also delete all rows of the tables that refer to it'**
  String get truncateCascade;

  /// Button that drops the table or view.
  ///
  /// In en, this message translates to:
  /// **'Drop'**
  String get dropConfirm;

  /// Button that deletes all rows of the table.
  ///
  /// In en, this message translates to:
  /// **'Truncate'**
  String get truncateConfirm;

  /// No description provided for @removeSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String removeSourceTitle(String name);

  /// No description provided for @removeSourceWarning.
  ///
  /// In en, this message translates to:
  /// **'The data source is removed from the list with its connection settings and saved password. The database itself is not changed.'**
  String get removeSourceWarning;

  /// No description provided for @consoleSourceTooltip.
  ///
  /// In en, this message translates to:
  /// **'Data source the queries run on'**
  String get consoleSourceTooltip;

  /// No description provided for @consoleWhereTooltip.
  ///
  /// In en, this message translates to:
  /// **'Where the queries run'**
  String get consoleWhereTooltip;

  /// No description provided for @consoleDatabaseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Database the queries run in; USE in a query changes it'**
  String get consoleDatabaseTooltip;

  /// No description provided for @consoleSchemaTooltip.
  ///
  /// In en, this message translates to:
  /// **'Schema the queries run in; SET search_path in a query changes it'**
  String get consoleSchemaTooltip;

  /// No description provided for @consoleNoDatabase.
  ///
  /// In en, this message translates to:
  /// **'No database'**
  String get consoleNoDatabase;

  /// Title of a tab with a table's structure editor; name is the table, or the table and the column or index it was opened for.
  ///
  /// In en, this message translates to:
  /// **'Modify {name}'**
  String structureTabTitle(String name);

  /// Folder of a table's columns in the structure editor's tree.
  ///
  /// In en, this message translates to:
  /// **'columns'**
  String get structureFolderColumns;

  /// Folder of a table's primary and unique keys in the structure editor's tree.
  ///
  /// In en, this message translates to:
  /// **'keys'**
  String get structureFolderKeys;

  /// Folder of a table's foreign keys in the structure editor's tree.
  ///
  /// In en, this message translates to:
  /// **'foreign keys'**
  String get structureFolderForeignKeys;

  /// Folder of a table's indexes in the structure editor's tree.
  ///
  /// In en, this message translates to:
  /// **'indexes'**
  String get structureFolderIndexes;

  /// Folder of a table's check constraints in the structure editor's tree.
  ///
  /// In en, this message translates to:
  /// **'checks'**
  String get structureFolderChecks;

  /// Folder of a table's triggers in the structure editor's tree.
  ///
  /// In en, this message translates to:
  /// **'triggers'**
  String get structureFolderTriggers;

  /// An item of the structure editor's Add menu and of the database tree's New submenu.
  ///
  /// In en, this message translates to:
  /// **'Column'**
  String get structureKindColumn;

  /// An item of the structure editor's Add menu: a primary or unique key.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get structureKindKey;

  /// An item of the structure editor's Add menu and of the database tree's New submenu.
  ///
  /// In en, this message translates to:
  /// **'Foreign Key'**
  String get structureKindForeignKey;

  /// An item of the structure editor's Add menu and of the database tree's New submenu.
  ///
  /// In en, this message translates to:
  /// **'Index'**
  String get structureKindIndex;

  /// An item of the structure editor's Add menu: a check constraint.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get structureKindCheck;

  /// An item of the structure editor's Add menu and of the database tree's New submenu.
  ///
  /// In en, this message translates to:
  /// **'Trigger'**
  String get structureKindTrigger;

  /// Tooltip of the structure editor's button that adds a column, key, index…
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get structureAdd;

  /// Tooltip of the structure editor's button that removes the selected item.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get structureRemove;

  /// Tooltip of the structure editor's button that copies the selected item.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get structureDuplicate;

  /// Tooltip of the structure editor's button that moves the selected item up.
  ///
  /// In en, this message translates to:
  /// **'Move Up'**
  String get structureMoveUp;

  /// Tooltip of the structure editor's button that moves the selected item down.
  ///
  /// In en, this message translates to:
  /// **'Move Down'**
  String get structureMoveDown;

  /// Shown in the structure editor's tree for a constraint without a name.
  ///
  /// In en, this message translates to:
  /// **'unnamed'**
  String get structureUnnamed;

  /// Shown after a column's type in the structure editor's tree when its values are numbered automatically.
  ///
  /// In en, this message translates to:
  /// **'auto increment'**
  String get structureAutoIncrementTag;

  /// Field label in the structure editor.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get structureName;

  /// Field label in the structure editor.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get structureComment;

  /// Field label in the structure editor: a MariaDB table's storage engine.
  ///
  /// In en, this message translates to:
  /// **'Engine'**
  String get structureEngine;

  /// Field label in the structure editor: how text is compared and sorted.
  ///
  /// In en, this message translates to:
  /// **'Collation'**
  String get structureCollation;

  /// Field label in the structure editor: the next value a MariaDB table's auto increment column gets.
  ///
  /// In en, this message translates to:
  /// **'Next auto increment'**
  String get structureNextAutoIncrement;

  /// Field label in the structure editor: what follows the column list of a SQLite table, such as STRICT.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get structureOptions;

  /// Field label in the structure editor.
  ///
  /// In en, this message translates to:
  /// **'Data type'**
  String get structureDataType;

  /// Checkbox label in the structure editor: the column does not accept NULL.
  ///
  /// In en, this message translates to:
  /// **'Not null'**
  String get structureNotNull;

  /// Checkbox label in the structure editor: the column's values are numbered automatically.
  ///
  /// In en, this message translates to:
  /// **'Auto increment'**
  String get structureAutoIncrement;

  /// Field label in the structure editor: an ordinary or a generated column.
  ///
  /// In en, this message translates to:
  /// **'Column kind'**
  String get structureColumnKind;

  /// A column kind in the structure editor: values are written into it.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get structureColumnKindNormal;

  /// A column kind in the structure editor: computed from an expression when read.
  ///
  /// In en, this message translates to:
  /// **'Generated, virtual'**
  String get structureColumnKindVirtual;

  /// A column kind in the structure editor: computed from an expression when written, and stored.
  ///
  /// In en, this message translates to:
  /// **'Generated, stored'**
  String get structureColumnKindStored;

  /// Field label in the structure editor: a column's default value as SQL.
  ///
  /// In en, this message translates to:
  /// **'Default expression'**
  String get structureDefault;

  /// Field label in the structure editor: a generated column's or a check's expression.
  ///
  /// In en, this message translates to:
  /// **'Expression'**
  String get structureExpression;

  /// Checkbox label in the structure editor: the column is left out of SELECT * (MariaDB's INVISIBLE).
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get structureHidden;

  /// Field label in the structure editor: what a column or a foreign key does when its row is updated.
  ///
  /// In en, this message translates to:
  /// **'On update'**
  String get structureOnUpdate;

  /// Field label in the structure editor: the columns of a key, an index or a foreign key.
  ///
  /// In en, this message translates to:
  /// **'Columns'**
  String get structureColumns;

  /// Checkbox label in the structure editor: the key is the table's primary key.
  ///
  /// In en, this message translates to:
  /// **'Primary key'**
  String get structurePrimaryKey;

  /// Checkbox label in the structure editor: the index allows no duplicates.
  ///
  /// In en, this message translates to:
  /// **'Unique'**
  String get structureUnique;

  /// Field label in the structure editor: the table a foreign key refers to.
  ///
  /// In en, this message translates to:
  /// **'Target table'**
  String get structureTargetTable;

  /// Field label in the structure editor: the columns a foreign key refers to.
  ///
  /// In en, this message translates to:
  /// **'Target columns'**
  String get structureTargetColumns;

  /// Field label in the structure editor: what a foreign key does when the referenced row is deleted.
  ///
  /// In en, this message translates to:
  /// **'On delete'**
  String get structureOnDelete;

  /// Field label in the structure editor: a trigger's WHEN condition.
  ///
  /// In en, this message translates to:
  /// **'Condition'**
  String get structureCondition;

  /// Field label in the structure editor: whether a trigger fires before or after the change.
  ///
  /// In en, this message translates to:
  /// **'Timing'**
  String get structureTiming;

  /// Field label in the structure editor: the changes a trigger fires on.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get structureEvents;

  /// Checkbox label in the structure editor: the trigger fires once per row, not once per statement.
  ///
  /// In en, this message translates to:
  /// **'For each row'**
  String get structureForEachRow;

  /// Field label in the structure editor: what a trigger does.
  ///
  /// In en, this message translates to:
  /// **'Body'**
  String get structureBody;

  /// Tooltip of the button that adds a column to a key's, an index's or a foreign key's column list.
  ///
  /// In en, this message translates to:
  /// **'Add a column'**
  String get structureAddColumnTo;

  /// Tooltip of the button that removes a column from a key's, an index's or a foreign key's column list.
  ///
  /// In en, this message translates to:
  /// **'Remove {column}'**
  String structureRemoveColumnFrom(String column);

  /// Title of the structure editor's pane with the statements that make the changes.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get structurePreview;

  /// Shown in the structure editor's preview while nothing was changed.
  ///
  /// In en, this message translates to:
  /// **'No changes'**
  String get structureNoChanges;

  /// Button of the structure editor: runs the statements that make the changes.
  ///
  /// In en, this message translates to:
  /// **'Execute'**
  String get structureExecute;

  /// Button of the structure editor: puts the statements into the table's console instead of running them.
  ///
  /// In en, this message translates to:
  /// **'Open in Console'**
  String get structureOpenInConsole;

  /// Button of the structure editor: drops the changes.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get structureReset;

  /// Shown in the structure editor when the connection that runs the changes failed to open.
  ///
  /// In en, this message translates to:
  /// **'Could not connect: {error}'**
  String structureConnectFailed(String error);

  /// Placeholder of an empty field that must be filled in.
  ///
  /// In en, this message translates to:
  /// **'required'**
  String get hintRequired;

  /// Placeholder of an empty optional field: nothing is set.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get hintNone;

  /// Placeholder of an empty field whose value the database chooses (engine, collation, next AUTO_INCREMENT).
  ///
  /// In en, this message translates to:
  /// **'database default'**
  String get hintDatabaseDefault;

  /// Placeholder of an empty constraint or index name: the database generates one.
  ///
  /// In en, this message translates to:
  /// **'named by the database'**
  String get hintNamedByDatabase;

  /// Placeholder of an empty column default.
  ///
  /// In en, this message translates to:
  /// **'no default'**
  String get hintNoDefault;

  /// Placeholder of the empty password field of a new data source.
  ///
  /// In en, this message translates to:
  /// **'no password'**
  String get hintNoPassword;

  /// Placeholder of a cell editor emptied on a non-NULL cell: the value becomes an empty string.
  ///
  /// In en, this message translates to:
  /// **'empty string'**
  String get hintEmptyString;

  /// Hint of the search field over a structure tab's tree.
  ///
  /// In en, this message translates to:
  /// **'Search structure'**
  String get structureSearchHint;

  /// What a screen reader says of a grid of rows.
  ///
  /// In en, this message translates to:
  /// **'Rows: {rows}, columns: {columns}'**
  String gridSemanticsLabel(int rows, int columns);

  /// What a screen reader says of the focused cell of a grid: its row number, its column's name and its value.
  ///
  /// In en, this message translates to:
  /// **'Row {row}, {column}: {value}'**
  String gridCellSemantics(int row, String column, String value);

  /// Settings category with the privacy policy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsCategoryPrivacy;

  /// Title of the setting that opens the privacy policy, and of the dialog showing it.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get settingPrivacyPolicyTitle;

  /// Description of the privacy policy entry; the policy text itself is English only.
  ///
  /// In en, this message translates to:
  /// **'What Rosebase keeps on this computer and what it sends over the network. The policy is in English.'**
  String get settingPrivacyPolicyDescription;

  /// Comma-separated words that find the privacy policy in the settings search.
  ///
  /// In en, this message translates to:
  /// **'privacy, policy, data, personal data, telemetry, tracking, statistics, logs, passwords, network, GDPR'**
  String get settingPrivacyPolicyKeywords;

  /// Button that opens the privacy policy.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get readPrivacyPolicy;

  /// Shown when the bundled privacy policy file cannot be loaded.
  ///
  /// In en, this message translates to:
  /// **'The policy could not be read from the app\'s files.'**
  String get privacyPolicyUnreadable;

  /// Shown when a clicked link could not be opened in the browser.
  ///
  /// In en, this message translates to:
  /// **'The desktop could not open {url}.'**
  String cannotOpenLink(String url);

  /// Settings category with the version, the licences and the app's links.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsCategoryAbout;

  /// Title of the setting that shows the running version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingVersionTitle;

  /// Description of the version entry; the button copies the version and the system.
  ///
  /// In en, this message translates to:
  /// **'The version of Rosebase that is running. Copy it with the system\'s for a problem report.'**
  String get settingVersionDescription;

  /// Comma-separated words that find the version in the settings search.
  ///
  /// In en, this message translates to:
  /// **'version, build, release, about'**
  String get settingVersionKeywords;

  /// Button while a newer release is out, in the settings and as the tooltip of the title bar's icon; it opens the release's notes.
  ///
  /// In en, this message translates to:
  /// **'Update to {version}'**
  String updateButton(String version);

  /// Under the notes of a newer release: the version that is running.
  ///
  /// In en, this message translates to:
  /// **'You have {version}.'**
  String updateRunningVersion(String version);

  /// Button that downloads the newer release's file: in the browser, or in the app when it checks the file and the user installs it with a command.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get updateDownload;

  /// Button that opens the newer release's page in the browser.
  ///
  /// In en, this message translates to:
  /// **'Release page'**
  String get updateReleasePage;

  /// How to update an AppImage.
  ///
  /// In en, this message translates to:
  /// **'Download the new AppImage and start it in place of this one.'**
  String get updateHowToAppImage;

  /// How to update the deb package; the command is code.
  ///
  /// In en, this message translates to:
  /// **'Download the package and install it over this one: `sudo apt install ./{file}`'**
  String updateHowToDeb(String file);

  /// How to update the Flatpak bundle; the command is code.
  ///
  /// In en, this message translates to:
  /// **'Download the bundle and install it over this one: `flatpak install ./{file}`'**
  String updateHowToFlatpak(String file);

  /// How to update the Nix package; the command is code.
  ///
  /// In en, this message translates to:
  /// **'Rosebase comes from a Nix flake: update its input (`nix flake update`) and rebuild.'**
  String get updateHowToNix;

  /// How to update the unpacked .tar.gz archive.
  ///
  /// In en, this message translates to:
  /// **'Download the archive and unpack it in place of this one.'**
  String get updateHowToArchive;

  /// How to update from the macOS disk image; Applications is the Finder's folder.
  ///
  /// In en, this message translates to:
  /// **'Download the disk image and drag Rosebase to Applications, replacing this one.'**
  String get updateHowToMac;

  /// How to update with the Windows installer.
  ///
  /// In en, this message translates to:
  /// **'Download the installer and run it: it replaces this version.'**
  String get updateHowToWindows;

  /// Title of the setting that turns the check for updates on and off.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get settingUpdatesTitle;

  /// Description of the update check setting.
  ///
  /// In en, this message translates to:
  /// **'Rosebase asks GitHub for new releases when it starts and once a day, and shows a newer one in its header. An alpha or beta is offered only to those who run one.'**
  String get settingUpdatesDescription;

  /// Comma-separated words that find the update check in the settings search.
  ///
  /// In en, this message translates to:
  /// **'update, new version, release, check, download'**
  String get settingUpdatesKeywords;

  /// The last check for updates found no newer release.
  ///
  /// In en, this message translates to:
  /// **'This is the latest version.'**
  String get updateUpToDate;

  /// The last check for updates could not read the releases.
  ///
  /// In en, this message translates to:
  /// **'Could not reach GitHub to check for updates.'**
  String get updateCheckFailed;

  /// A check for updates is running.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates…'**
  String get updateChecking;

  /// Button that checks for updates at once.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get checkForUpdatesNow;

  /// Settings category with the settings file and, later, the backup to GitHub Gist.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get settingsCategoryBackup;

  /// Title of the setting that exports and imports the settings as a file.
  ///
  /// In en, this message translates to:
  /// **'Settings file'**
  String get settingSettingsFileTitle;

  /// Description of the settings file setting; says what the file does not hold.
  ///
  /// In en, this message translates to:
  /// **'Saves the settings and the keyboard shortcuts to a file, or takes them from one, such as a file saved on another computer. Data sources, passwords, query history and open tabs are not in it.'**
  String get settingSettingsFileDescription;

  /// Comma-separated words that find the settings file in the settings search.
  ///
  /// In en, this message translates to:
  /// **'export, import, transfer, move, copy, backup, file, shortcuts'**
  String get settingSettingsFileKeywords;

  /// Button that saves the settings to a file the user picks.
  ///
  /// In en, this message translates to:
  /// **'Export…'**
  String get settingsExport;

  /// Button that reads the settings from a file the user picks.
  ///
  /// In en, this message translates to:
  /// **'Import…'**
  String get settingsImport;

  /// Button that goes back to the settings an import replaced.
  ///
  /// In en, this message translates to:
  /// **'Undo the import'**
  String get settingsRestore;

  /// The settings an import replaced are back.
  ///
  /// In en, this message translates to:
  /// **'The settings from before the import are back.'**
  String get settingsRestored;

  /// Name of the settings file type in the file dialogs.
  ///
  /// In en, this message translates to:
  /// **'Rosebase settings'**
  String get settingsFileType;

  /// The settings were saved to a file.
  ///
  /// In en, this message translates to:
  /// **'Settings saved to {path}'**
  String settingsExported(String path);

  /// Why a file cannot be read: it is not a settings file. Ends 'Cannot read {path}: …'.
  ///
  /// In en, this message translates to:
  /// **'it is not a Rosebase settings file'**
  String get settingsNotSettingsFile;

  /// Why a file cannot be read: it holds another app's settings. Ends 'Cannot read {path}: …'.
  ///
  /// In en, this message translates to:
  /// **'it holds the settings of {app}'**
  String settingsOtherApp(String app);

  /// Why a file cannot be read: a newer version wrote it. Ends 'Cannot read {path}: …'.
  ///
  /// In en, this message translates to:
  /// **'it was saved by Rosebase {version}, which is newer than this one: update Rosebase to import it'**
  String settingsNewer(String version);

  /// An imported file holds the settings the app has already.
  ///
  /// In en, this message translates to:
  /// **'The file holds the settings you have now.'**
  String get settingsSame;

  /// Title of the dialog that confirms an import of settings.
  ///
  /// In en, this message translates to:
  /// **'Import settings?'**
  String get settingsImportTitle;

  /// What an import of settings costs: the settings it replaces are kept only until the next import.
  ///
  /// In en, this message translates to:
  /// **'The settings you have now are kept until the next import: Undo the import brings them back.'**
  String get settingsImportWarning;

  /// Button that imports the settings.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get settingsImportConfirm;

  /// Above the list of the settings an import changes.
  ///
  /// In en, this message translates to:
  /// **'These settings change:'**
  String get settingsImportChanges;

  /// The settings of a file were imported.
  ///
  /// In en, this message translates to:
  /// **'Settings imported.'**
  String get settingsImported;

  /// Title of the setting that backs up the settings file to a GitHub gist; Gist is GitHub's product name.
  ///
  /// In en, this message translates to:
  /// **'GitHub Gist'**
  String get settingGistTitle;

  /// Description of the gist backup; says who can read a secret gist.
  ///
  /// In en, this message translates to:
  /// **'Saves the settings file to a secret gist of your GitHub account and restores it from there, such as on another computer. A secret gist is not listed or searchable, but anyone who has its link can read it; it holds no data source or password.'**
  String get settingGistDescription;

  /// Comma-separated words that find the gist backup in the settings search.
  ///
  /// In en, this message translates to:
  /// **'github, gist, backup, cloud, sync, restore, sign in'**
  String get settingGistKeywords;

  /// Button that starts signing in to GitHub.
  ///
  /// In en, this message translates to:
  /// **'Sign in to GitHub…'**
  String get gistSignIn;

  /// The GitHub account the app is signed in to.
  ///
  /// In en, this message translates to:
  /// **'Signed in to GitHub as {login}'**
  String gistSignedIn(String login);

  /// Button that saves the settings to the gist.
  ///
  /// In en, this message translates to:
  /// **'Save to the gist'**
  String get gistSave;

  /// Button that reads the settings from the gist and shows what they change.
  ///
  /// In en, this message translates to:
  /// **'Restore from the gist…'**
  String get gistRestore;

  /// Button that signs the app out of GitHub.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get gistSignOut;

  /// The settings were saved to the gist.
  ///
  /// In en, this message translates to:
  /// **'Settings saved to your secret gist.'**
  String get gistSaved;

  /// The GitHub account has no gist with the settings to restore.
  ///
  /// In en, this message translates to:
  /// **'This GitHub account has no settings gist yet: save to it first.'**
  String get gistEmpty;

  /// The gist holds no settings this app reads; reason says why.
  ///
  /// In en, this message translates to:
  /// **'The gist cannot be read: {reason}'**
  String gistNotRead(String reason);

  /// A call to GitHub failed.
  ///
  /// In en, this message translates to:
  /// **'GitHub could not be reached. Try again later.'**
  String get gistFailed;

  /// GitHub refused the saved sign-in; the app signed out.
  ///
  /// In en, this message translates to:
  /// **'GitHub no longer accepts this sign-in: sign in again.'**
  String get gistSignInAgain;

  /// The app signed out of GitHub; the gist is not deleted.
  ///
  /// In en, this message translates to:
  /// **'Signed out of GitHub. The gist stays in your account.'**
  String get gistSignedOut;

  /// Title of the dialog that signs in to GitHub with a code.
  ///
  /// In en, this message translates to:
  /// **'Sign in to GitHub'**
  String get gitHubSignInTitle;

  /// How to sign in: open GitHub and enter the code shown under this text.
  ///
  /// In en, this message translates to:
  /// **'Open GitHub and enter this code there. Rosebase asks only to read and write your gists.'**
  String get gitHubSignInSteps;

  /// Button that copies the sign-in code.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get gitHubCopyCode;

  /// Button that opens GitHub's page for entering the code.
  ///
  /// In en, this message translates to:
  /// **'Open GitHub'**
  String get gitHubOpen;

  /// The app asks GitHub for a sign-in code.
  ///
  /// In en, this message translates to:
  /// **'Asking GitHub for a code…'**
  String get gitHubConnecting;

  /// The app waits until the user has entered the code on GitHub.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the code to be entered on GitHub…'**
  String get gitHubWaiting;

  /// The user refused the app on GitHub.
  ///
  /// In en, this message translates to:
  /// **'The sign-in was refused on GitHub.'**
  String get gitHubDenied;

  /// The sign-in code expired.
  ///
  /// In en, this message translates to:
  /// **'The code expired before it was entered: cancel and sign in again.'**
  String get gitHubExpired;

  /// Button that downloads the newer release, installs it in place of the running app and restarts the app.
  ///
  /// In en, this message translates to:
  /// **'Install and restart'**
  String get updateInstall;

  /// Under the notes of a newer release, when the app installs it itself.
  ///
  /// In en, this message translates to:
  /// **'Rosebase downloads the new version, checks that it is the release\'s, puts it in place of this one and restarts.'**
  String get updateHowToSelf;

  /// Under a progress bar while the newer release downloads.
  ///
  /// In en, this message translates to:
  /// **'Downloading the new version…'**
  String get updateDownloading;

  /// The newer release is installed and the app is closing to start it.
  ///
  /// In en, this message translates to:
  /// **'Restarting…'**
  String get updateRestarting;

  /// Under the notes of a newer release, when the app downloads and checks it and the user installs it with a command (Flatpak).
  ///
  /// In en, this message translates to:
  /// **'Rosebase downloads the new version to your Downloads folder, checks that it is the release\'s, and gives the command that installs it.'**
  String get updateHowToDownloadSelf;

  /// Over the command that installs the release the app has downloaded and checked; the command follows.
  ///
  /// In en, this message translates to:
  /// **'The new version is downloaded and checked. Install it with this command in a terminal, then restart Rosebase:'**
  String get updateDownloaded;

  /// The button that copied the install command, after it did.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get updateCommandCopied;

  /// Button that downloads the newer release's file in the browser, when the app could not.
  ///
  /// In en, this message translates to:
  /// **'Download in browser'**
  String get updateDownloadInBrowser;

  /// The app could not write the download into the user's downloads folder.
  ///
  /// In en, this message translates to:
  /// **'Rosebase cannot save the new version to your Downloads folder. Download it in the browser.'**
  String get updateFailedUnsaved;

  /// The newer release could not be downloaded.
  ///
  /// In en, this message translates to:
  /// **'The new version could not be downloaded. Try again, or download it yourself.'**
  String get updateFailedNetwork;

  /// The download failed the signature or checksum check and was not installed.
  ///
  /// In en, this message translates to:
  /// **'The download does not match the release\'s signature, so it was not installed. Download the new version from the release page.'**
  String get updateFailedRejected;

  /// The app may not write where it is installed, so it cannot replace itself.
  ///
  /// In en, this message translates to:
  /// **'Rosebase cannot write to the folder it is installed in. Download the new version yourself.'**
  String get updateFailedUnwritable;

  /// Installing the downloaded release failed for a reason other than the network, the signature or the permissions.
  ///
  /// In en, this message translates to:
  /// **'The new version could not be installed. Download it yourself.'**
  String get updateFailedInstall;

  /// The newer release is in place but the app could not start it.
  ///
  /// In en, this message translates to:
  /// **'The new version is installed: start Rosebase again to run it.'**
  String get updateFailedRestart;

  /// The running version and its build number.
  ///
  /// In en, this message translates to:
  /// **'{version}, build {build}'**
  String versionWithBuild(String version, String build);

  /// Tooltip of the button that copies the version and the system.
  ///
  /// In en, this message translates to:
  /// **'Copy the version and the system'**
  String get copyVersionTooltip;

  /// Shown after the version and the system were copied.
  ///
  /// In en, this message translates to:
  /// **'Copied the version and the system'**
  String get versionCopied;

  /// Title of the entry that opens the changelog on GitHub.
  ///
  /// In en, this message translates to:
  /// **'Changelog'**
  String get settingChangelogTitle;

  /// Description of the changelog entry.
  ///
  /// In en, this message translates to:
  /// **'What changed in each release, on GitHub.'**
  String get settingChangelogDescription;

  /// Comma-separated words that find the changelog in the settings search.
  ///
  /// In en, this message translates to:
  /// **'changelog, changes, release notes, what\'s new, history'**
  String get settingChangelogKeywords;

  /// Title of the entry that opens the issues on GitHub.
  ///
  /// In en, this message translates to:
  /// **'Issues'**
  String get settingIssuesTitle;

  /// Description of the issues entry.
  ///
  /// In en, this message translates to:
  /// **'Report a problem or suggest a feature on GitHub.'**
  String get settingIssuesDescription;

  /// Comma-separated words that find the issues in the settings search.
  ///
  /// In en, this message translates to:
  /// **'issues, bug, problem, report, feedback, feature request, support'**
  String get settingIssuesKeywords;

  /// Title of the entry that shows the licences.
  ///
  /// In en, this message translates to:
  /// **'Licences'**
  String get settingLicencesTitle;

  /// Description of the licences entry.
  ///
  /// In en, this message translates to:
  /// **'Rosebase is open source under the MIT License and is built with open-source packages, each under its own licence.'**
  String get settingLicencesDescription;

  /// Comma-separated words that find the licences in the settings search.
  ///
  /// In en, this message translates to:
  /// **'licence, license, open source, MIT, copyright, legal, third party'**
  String get settingLicencesKeywords;

  /// Button that shows the licences.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get showLicences;

  /// Button that opens a web page in the browser.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openLinkButton;

  /// Title of the entry that starts a bug report, and of its dialog.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get settingReportProblemTitle;

  /// Description of the bug report entry.
  ///
  /// In en, this message translates to:
  /// **'Opens a bug report on GitHub with the version and the system filled in. The log goes in only if you add it after seeing it.'**
  String get settingReportProblemDescription;

  /// Comma-separated words that find the bug report in the settings search.
  ///
  /// In en, this message translates to:
  /// **'report, problem, bug, crash, error, log, feedback, issue'**
  String get settingReportProblemKeywords;

  /// Button that opens the bug report dialog.
  ///
  /// In en, this message translates to:
  /// **'Report…'**
  String get reportProblemButton;

  /// Explains what opening the report sends and when it becomes public.
  ///
  /// In en, this message translates to:
  /// **'Opens the bug report form on GitHub with what is below. The browser sends it to GitHub as the page opens; the report is published only when you submit it there, and issues are public.'**
  String get reportProblemIntro;

  /// Label of the version the report holds.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get reportVersionLabel;

  /// Label of the system the report holds.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get reportSystemLabel;

  /// Checkbox that adds the log shown below to the report.
  ///
  /// In en, this message translates to:
  /// **'Add the log as shown'**
  String get reportAddLog;

  /// How much of the log fits into the report's address.
  ///
  /// In en, this message translates to:
  /// **'The last {shown} of the log\'s {total} lines fit into the report. To send all of it, attach the files from the log\'s folder.'**
  String reportLogFits(int shown, int total);

  /// Button that opens the log's folder in the file manager.
  ///
  /// In en, this message translates to:
  /// **'Open the log folder'**
  String get openLogFolder;

  /// Button that opens the bug report on GitHub.
  ///
  /// In en, this message translates to:
  /// **'Open on GitHub'**
  String get openOnGitHub;

  /// Shown when the log files could not be read.
  ///
  /// In en, this message translates to:
  /// **'The log could not be read.'**
  String get logUnreadable;

  /// Shown when the log has no text.
  ///
  /// In en, this message translates to:
  /// **'The log is empty.'**
  String get logEmpty;

  /// Checkbox of a server data source that turns its SSH tunnel on.
  ///
  /// In en, this message translates to:
  /// **'Connect through an SSH tunnel'**
  String get sshTunnel;

  /// Under the SSH tunnel checkbox: the database's host and port are resolved by the SSH server.
  ///
  /// In en, this message translates to:
  /// **'The host and port above are as the SSH server sees them.'**
  String get sshTunnelHint;

  /// No description provided for @fieldSshHost.
  ///
  /// In en, this message translates to:
  /// **'SSH host'**
  String get fieldSshHost;

  /// No description provided for @fieldSshPort.
  ///
  /// In en, this message translates to:
  /// **'SSH port'**
  String get fieldSshPort;

  /// No description provided for @fieldSshUser.
  ///
  /// In en, this message translates to:
  /// **'SSH user'**
  String get fieldSshUser;

  /// Label of the choice between password, key file and SSH agent.
  ///
  /// In en, this message translates to:
  /// **'Sign in with'**
  String get fieldSshAuth;

  /// No description provided for @sshAuthPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get sshAuthPassword;

  /// No description provided for @sshAuthKey.
  ///
  /// In en, this message translates to:
  /// **'Key file'**
  String get sshAuthKey;

  /// No description provided for @sshAuthAgent.
  ///
  /// In en, this message translates to:
  /// **'SSH agent'**
  String get sshAuthAgent;

  /// No description provided for @fieldKeyFile.
  ///
  /// In en, this message translates to:
  /// **'Key file'**
  String get fieldKeyFile;

  /// Tooltip of the button that opens a file dialog for the SSH key.
  ///
  /// In en, this message translates to:
  /// **'Choose a key file'**
  String get chooseKeyFile;

  /// No description provided for @fieldSshPassword.
  ///
  /// In en, this message translates to:
  /// **'SSH password'**
  String get fieldSshPassword;

  /// No description provided for @fieldPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Key passphrase'**
  String get fieldPassphrase;

  /// Placeholder of the empty passphrase field of an SSH key.
  ///
  /// In en, this message translates to:
  /// **'no passphrase'**
  String get hintNoPassphrase;

  /// No description provided for @sshAgentNote.
  ///
  /// In en, this message translates to:
  /// **'Signs in with the keys of the running SSH agent.'**
  String get sshAgentNote;

  /// Under a data source with an SSH tunnel: where its secrets are kept.
  ///
  /// In en, this message translates to:
  /// **'The passwords and the key\'s passphrase are kept in the desktop keyring.'**
  String get secretsInKeyring;

  /// A PostgreSQL data source with an SSH tunnel cannot use the TLS mode verify-full; require is the other TLS mode. Keep verify-full and require as they are.
  ///
  /// In en, this message translates to:
  /// **'verify-full cannot check the certificate through an SSH tunnel: choose require.'**
  String get sshVerifyFullUnsupported;

  /// The SSH server's key the app trusts, such as: ssh-ed25519 SHA256:…
  ///
  /// In en, this message translates to:
  /// **'Trusted host key: {key}'**
  String trustedHostKey(String key);

  /// Button that removes the trusted SSH host key, so that the next connection asks again.
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get forgetHostKey;

  /// Title of the question about an SSH server seen for the first time; server is host:port.
  ///
  /// In en, this message translates to:
  /// **'Trust the SSH server {server}?'**
  String hostKeyTitle(String server);

  /// No description provided for @hostKeyWarning.
  ///
  /// In en, this message translates to:
  /// **'Its host key is not known yet. Compare the fingerprint below with the one the server\'s administrator gives you: if they differ, someone may stand between you and the server.'**
  String get hostKeyWarning;

  /// No description provided for @hostKeyTrust.
  ///
  /// In en, this message translates to:
  /// **'Trust and connect'**
  String get hostKeyTrust;

  /// Over a tab's result when its connection was lost; reason is the driver's text, in English.
  ///
  /// In en, this message translates to:
  /// **'The connection was lost ({reason}). The next query connects again; what its session held, such as an open transaction or the schema it changed to, is gone.'**
  String connectionLostNotice(String reason);

  /// A submit of row changes whose connection was lost before COMMIT.
  ///
  /// In en, this message translates to:
  /// **'The connection was lost before the changes were committed ({reason}), so the server rolled them back: nothing was written. The changes are still here; Submit connects again.'**
  String lostBeforeCommit(String reason);

  /// A submit whose connection was lost while COMMIT ran: it is not known whether the changes were written.
  ///
  /// In en, this message translates to:
  /// **'The connection was lost while the changes were committed ({reason}): they may or may not be written. Reload the rows to see before submitting again, which could write them twice.'**
  String lostDuringCommit(String reason);

  /// A manual transaction lost with its connection.
  ///
  /// In en, this message translates to:
  /// **'The connection was lost ({reason}), and the server rolled back the open transaction: the changes submitted into it are not in the database. The changes still shown are not written either; Submit connects again and starts a new transaction.'**
  String lostTransaction(String reason);

  /// Title of the dialog about a commit whose outcome is unknown.
  ///
  /// In en, this message translates to:
  /// **'Changes may be written'**
  String get changesMayBeWritten;

  /// No description provided for @transactionRolledBack.
  ///
  /// In en, this message translates to:
  /// **'Transaction rolled back'**
  String get transactionRolledBack;

  /// A structure change whose connection was lost before anything took effect.
  ///
  /// In en, this message translates to:
  /// **'The connection was lost before the changes were committed ({reason}): the table is unchanged. Execute connects again.'**
  String structureLostUnchanged(String reason);

  /// A structure change whose connection was lost while it was committed.
  ///
  /// In en, this message translates to:
  /// **'The connection was lost while the changes were committed ({reason}): they may or may not be applied. The table was read again; compare it with what you meant.'**
  String structureLostCommit(String reason);

  /// A structure change on a database that commits each statement (MariaDB), lost after some statements ran. The statement that was running follows.
  ///
  /// In en, this message translates to:
  /// **'The connection was lost ({reason}) {applied, plural, =0{before any statement took effect} =1{after 1 statement took effect} other{after {applied} statements took effect}}; the table was read again. This statement may or may not have been applied:'**
  String structureLostPartly(int applied, String reason);

  /// No description provided for @structureNotRun.
  ///
  /// In en, this message translates to:
  /// **'These did not run:'**
  String get structureNotRun;

  /// After a failed statement of a structure change on a database that commits each statement; driver is MariaDB.
  ///
  /// In en, this message translates to:
  /// **'{driver} commits each statement: the ones before this took effect, and the table was read again.'**
  String structureAppliedBefore(String driver);

  /// Checkbox of a data source that makes it read-only.
  ///
  /// In en, this message translates to:
  /// **'Read-only'**
  String get readOnlySource;

  /// Under the read-only checkbox of a data source.
  ///
  /// In en, this message translates to:
  /// **'The database refuses changes, so that nothing is changed by accident. A console can turn this off with SQL; only the user\'s rights stop that.'**
  String get readOnlySourceHint;

  /// Tooltip of the lock beside a read-only data source in the tree.
  ///
  /// In en, this message translates to:
  /// **'Read-only: the database refuses changes'**
  String get readOnlySourceTooltip;

  /// Muted text beside a disabled menu item that would change a read-only data source.
  ///
  /// In en, this message translates to:
  /// **'read-only'**
  String get readOnlyDetail;

  /// Why a table's rows cannot be edited.
  ///
  /// In en, this message translates to:
  /// **'The data source is read-only: its rows cannot be changed or imported here.'**
  String get readOnlySourceBlocked;

  /// Over the structure changes of a read-only data source; Execute is off.
  ///
  /// In en, this message translates to:
  /// **'The data source is read-only: the changes can be prepared and opened in a console, but not executed here.'**
  String get readOnlyStructure;

  /// No description provided for @actionMakeReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Make read-only'**
  String get actionMakeReadOnly;

  /// Menu item that turns a data source's read-only mode off.
  ///
  /// In en, this message translates to:
  /// **'Allow changes'**
  String get actionAllowChanges;

  /// Submenu of a data source: the colour it is marked with in the tree, on its tabs and in its consoles.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get actionColour;

  /// No colour for a data source.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get colourNone;

  /// No description provided for @colourRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get colourRed;

  /// No description provided for @colourOrange.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get colourOrange;

  /// No description provided for @colourYellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get colourYellow;

  /// No description provided for @colourGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get colourGreen;

  /// No description provided for @colourTeal.
  ///
  /// In en, this message translates to:
  /// **'Teal'**
  String get colourTeal;

  /// No description provided for @colourBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get colourBlue;

  /// No description provided for @colourPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get colourPurple;

  /// No description provided for @colourPink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get colourPink;

  /// No description provided for @colourGrey.
  ///
  /// In en, this message translates to:
  /// **'Grey'**
  String get colourGrey;

  /// PostgreSQL's schema.
  ///
  /// In en, this message translates to:
  /// **'Drop schema {name}?'**
  String dropSchemaTitle(String name);

  /// A MariaDB database, deleted on the server.
  ///
  /// In en, this message translates to:
  /// **'Drop database {name}?'**
  String dropDatabaseTitle(String name);

  /// No description provided for @dropSchemaWarning.
  ///
  /// In en, this message translates to:
  /// **'The schema is deleted on the server, and the tabs of its tables are closed. This cannot be undone.'**
  String get dropSchemaWarning;

  /// No description provided for @dropDatabaseWarning.
  ///
  /// In en, this message translates to:
  /// **'The database is deleted on the server with all its tables and their rows, and their tabs are closed. This cannot be undone.'**
  String get dropDatabaseWarning;

  /// Follows dropDatabaseWarning when the database is the one the data source connects to by default.
  ///
  /// In en, this message translates to:
  /// **'{name} is the data source\'s default database: the data source is left without one.'**
  String dropDefaultDatabaseWarning(String name);

  /// Checkbox that adds CASCADE to a DROP SCHEMA statement.
  ///
  /// In en, this message translates to:
  /// **'CASCADE: also drop everything in it and what depends on that. Without it, only an empty schema can be dropped'**
  String get dropSchemaCascade;

  /// Several tables selected in the database tree.
  ///
  /// In en, this message translates to:
  /// **'Drop the selected tables ({count})?'**
  String dropTablesTitle(int count);

  /// No description provided for @dropViewsTitle.
  ///
  /// In en, this message translates to:
  /// **'Drop the selected views ({count})?'**
  String dropViewsTitle(int count);

  /// No description provided for @dropTablesAndViewsTitle.
  ///
  /// In en, this message translates to:
  /// **'Drop the selected tables and views ({count})?'**
  String dropTablesAndViewsTitle(int count);

  /// No description provided for @dropSchemasTitle.
  ///
  /// In en, this message translates to:
  /// **'Drop the selected schemas ({count})?'**
  String dropSchemasTitle(int count);

  /// No description provided for @dropDatabasesTitle.
  ///
  /// In en, this message translates to:
  /// **'Drop the selected databases ({count})?'**
  String dropDatabasesTitle(int count);

  /// No description provided for @truncateTablesTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all rows of the selected tables ({count})?'**
  String truncateTablesTitle(int count);

  /// Several data sources selected in the database tree.
  ///
  /// In en, this message translates to:
  /// **'Remove the selected data sources ({count})?'**
  String removeSourcesTitle(int count);

  /// Several tables, views or databases.
  ///
  /// In en, this message translates to:
  /// **'They are deleted with everything in them, and their tabs are closed. This cannot be undone.'**
  String get dropSeveralWarning;

  /// No description provided for @truncateSeveralWarning.
  ///
  /// In en, this message translates to:
  /// **'The tables stay, all their rows are deleted. This cannot be undone.'**
  String get truncateSeveralWarning;

  /// No description provided for @removeSourcesWarning.
  ///
  /// In en, this message translates to:
  /// **'The data sources are removed from the list with their connection settings and saved passwords. The databases themselves are not changed.'**
  String get removeSourcesWarning;

  /// In the dialog that drops or empties several objects, when some went through and the listed statements are left.
  ///
  /// In en, this message translates to:
  /// **'Done: {done} of {total}. The statements left are shown here.'**
  String changePartlyMade(int done, int total);

  /// Why the rows of a table cannot be changed although its data source can be; reason is TableWriteBlock's name.
  ///
  /// In en, this message translates to:
  /// **'{reason, select, calculatedColumns{This table has calculated columns, which are not written here.} columnType{This table has a column of a type that is not written here.} oldFormat{Access 97 files are not changed here.} openInAccess{Access has this file open; close it there to change it here.} linkedTable{This table is linked from another file, which is read here, not changed.} other{Access 97 files are not changed here.}}'**
  String tableNotWritable(String reason);

  /// Shown over the structure editor of a table whose driver writes rows but not table definitions.
  ///
  /// In en, this message translates to:
  /// **'Table definitions of {driver} files are not changed here: the changes can be prepared and opened in a console.'**
  String structureNotAltered(String driver);

  /// Group of the database tree holding the forms stored in an Access file.
  ///
  /// In en, this message translates to:
  /// **'Forms'**
  String get treeForms;

  /// No description provided for @formFirstRecord.
  ///
  /// In en, this message translates to:
  /// **'First record'**
  String get formFirstRecord;

  /// No description provided for @formPreviousRecord.
  ///
  /// In en, this message translates to:
  /// **'Previous record'**
  String get formPreviousRecord;

  /// No description provided for @formNextRecord.
  ///
  /// In en, this message translates to:
  /// **'Next record'**
  String get formNextRecord;

  /// No description provided for @formLastRecord.
  ///
  /// In en, this message translates to:
  /// **'Last record'**
  String get formLastRecord;

  /// A form's position among its records, as Access' navigation bar shows it.
  ///
  /// In en, this message translates to:
  /// **'Record {current} of {count}'**
  String formRecordOf(int current, int count);

  /// Why a form's records cannot be changed in it; reason is FormReadOnlyReason's name.
  ///
  /// In en, this message translates to:
  /// **'{reason, select, form{The form itself does not allow edits.} source{The form\'s records are not rows of one table of this file, so they are only shown.} noKey{The form\'s table has no primary key among its fields, so its rows cannot be found to change them.} other{The form\'s table cannot be changed here, or the data source is read-only.}}'**
  String formReadOnly(String reason);

  /// Shown when a form's event is VBA code, which the app does not run.
  ///
  /// In en, this message translates to:
  /// **'This runs VBA code ({handler}), which is not run here.'**
  String formVbaNotRun(String handler);

  /// No description provided for @formActionNotRun.
  ///
  /// In en, this message translates to:
  /// **'Macro action {action} is not run here.'**
  String formActionNotRun(String action);

  /// No description provided for @formMacroFailed.
  ///
  /// In en, this message translates to:
  /// **'The macro could not run: {message}'**
  String formMacroFailed(String message);

  /// No description provided for @formNewRecord.
  ///
  /// In en, this message translates to:
  /// **'New record'**
  String get formNewRecord;

  /// In the record counter of a form while a new record is typed.
  ///
  /// In en, this message translates to:
  /// **'New record'**
  String get formNewRecordShown;

  /// No description provided for @formSaveRecord.
  ///
  /// In en, this message translates to:
  /// **'Save record'**
  String get formSaveRecord;

  /// No description provided for @formCancelRecord.
  ///
  /// In en, this message translates to:
  /// **'Discard new record'**
  String get formCancelRecord;

  /// No description provided for @formDeleteRecord.
  ///
  /// In en, this message translates to:
  /// **'Delete record'**
  String get formDeleteRecord;

  /// No description provided for @formDeleteRecordTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this record from {table}?'**
  String formDeleteRecordTitle(String table);

  /// No description provided for @formDeleteRecordWarning.
  ///
  /// In en, this message translates to:
  /// **'The row is deleted from the file at once and cannot be restored.'**
  String get formDeleteRecordWarning;

  /// No description provided for @treeModules.
  ///
  /// In en, this message translates to:
  /// **'Modules'**
  String get treeModules;

  /// No description provided for @vbaShownNotRun.
  ///
  /// In en, this message translates to:
  /// **'VBA code is shown here, not run.'**
  String get vbaShownNotRun;

  /// No description provided for @vbaModuleMissing.
  ///
  /// In en, this message translates to:
  /// **'The file has no VBA module named {module}.'**
  String vbaModuleMissing(String module);

  /// No description provided for @vbaProcedureMissing.
  ///
  /// In en, this message translates to:
  /// **'The file\'s VBA has no procedure {procedure}.'**
  String vbaProcedureMissing(String procedure);

  /// No description provided for @vbaOpenModule.
  ///
  /// In en, this message translates to:
  /// **'Open module'**
  String get vbaOpenModule;

  /// Title of the dialog that shows the VBA code behind a button.
  ///
  /// In en, this message translates to:
  /// **'VBA: {procedure}'**
  String vbaCodeTitle(String procedure);

  /// No description provided for @treeReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get treeReports;

  /// No description provided for @reportRefresh.
  ///
  /// In en, this message translates to:
  /// **'Lay out again'**
  String get reportRefresh;

  /// No description provided for @reportZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get reportZoomOut;

  /// No description provided for @reportZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get reportZoomIn;

  /// No description provided for @reportFitWidth.
  ///
  /// In en, this message translates to:
  /// **'Fit the width'**
  String get reportFitWidth;

  /// No description provided for @reportPages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String reportPages(int count);

  /// No description provided for @reportErrors.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{An expression could not be computed; its controls show #Error:} other{{count} expressions could not be computed; their controls show #Error:}}\n{reasons}'**
  String reportErrors(int count, String reasons);

  /// No description provided for @reportPageLabel.
  ///
  /// In en, this message translates to:
  /// **'Page {number}'**
  String reportPageLabel(int number);

  /// Title of the confirmation before a form's macro runs an action query or RunSQL statement.
  ///
  /// In en, this message translates to:
  /// **'Run a statement that changes rows?'**
  String get macroChangeTitle;

  /// No description provided for @macroChangeWarning.
  ///
  /// In en, this message translates to:
  /// **'The form\'s macro runs it on the file at once; the rows it changes cannot be restored.'**
  String get macroChangeWarning;

  /// No description provided for @macroChangeRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get macroChangeRun;

  /// Title of the dialog that asks for the password of an encrypted database file; name is the data source's.
  ///
  /// In en, this message translates to:
  /// **'Password of {name}'**
  String passwordTitle(String name);

  /// No description provided for @passwordWrong.
  ///
  /// In en, this message translates to:
  /// **'This password does not open the file.'**
  String get passwordWrong;

  /// No description provided for @passwordRemember.
  ///
  /// In en, this message translates to:
  /// **'Remember in the desktop keyring'**
  String get passwordRemember;

  /// No description provided for @passwordOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get passwordOpen;

  /// Cell menu item of an Access attachment column: pick a file to attach to the row.
  ///
  /// In en, this message translates to:
  /// **'Attach a file…'**
  String get cellMenuAttachFile;

  /// No description provided for @cellMenuSaveAttachments.
  ///
  /// In en, this message translates to:
  /// **'Save attachments…'**
  String get cellMenuSaveAttachments;

  /// Notice after the attachments of a cell were saved; folder is where.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file saved to {folder}} other{{count} files saved to {folder}}}'**
  String attachmentsSaved(int count, String folder);

  /// Beside a font family that comes with the app, in a font picker.
  ///
  /// In en, this message translates to:
  /// **'built-in'**
  String get fontBuiltIn;

  /// No description provided for @fontDesktop.
  ///
  /// In en, this message translates to:
  /// **'desktop font'**
  String get fontDesktop;

  /// Text of the field in the middle of the title bar that opens the search of data sources, tables, columns, tabs and settings.
  ///
  /// In en, this message translates to:
  /// **'Go to a table, tab or setting…'**
  String get commandFieldHint;

  /// Beside the keys of the search in the status bar: what they open.
  ///
  /// In en, this message translates to:
  /// **'Commands'**
  String get statusCommands;

  /// Status bar: the active table tab has a transaction that is neither committed nor rolled back.
  ///
  /// In en, this message translates to:
  /// **'Transaction open'**
  String get statusTransactionOpen;

  /// Title of the pane with the database tree.
  ///
  /// In en, this message translates to:
  /// **'Data sources'**
  String get explorerTitle;

  /// Tag beside a read-only data source in the tree; keep it as short.
  ///
  /// In en, this message translates to:
  /// **'RO'**
  String get readOnlyTag;

  /// Tag beside a data source that connects through an SSH tunnel; keep it as short.
  ///
  /// In en, this message translates to:
  /// **'SSH'**
  String get sshTag;

  /// Tooltip of the SSH tag of a data source.
  ///
  /// In en, this message translates to:
  /// **'Connects through an SSH tunnel'**
  String get sshTagTooltip;

  /// Tooltip of the dot of a data source with an open connection.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get sourceConnected;

  /// Tooltip of the dot of a data source without an open connection.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get sourceNotConnected;

  /// Beside the title of the data sources: how many have an open connection.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String sourcesActive(int count);

  /// Band over a table's rows: how many changes are not written yet.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unsaved change} other{{count} unsaved changes}}'**
  String pendingChanges(int count);

  /// Band over a table's rows: how many cells were changed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 cell} other{{count} cells}}'**
  String pendingCells(int count);

  /// Band over a table's rows: how many rows were added.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new row} other{{count} new rows}}'**
  String pendingAddedRows(int count);

  /// Band over a table's rows: how many rows are to be deleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 row deleted} other{{count} rows deleted}}'**
  String pendingDeletedRows(int count);

  /// Button of the band of unsaved changes that shows the statements that write them.
  ///
  /// In en, this message translates to:
  /// **'Show SQL'**
  String get showSqlButton;

  /// Button of the band of unsaved changes that throws them away.
  ///
  /// In en, this message translates to:
  /// **'Revert'**
  String get revertButton;

  /// Tooltip of the dot on a tab whose table has changes not submitted yet.
  ///
  /// In en, this message translates to:
  /// **'Changes not submitted yet'**
  String get pendingTabTooltip;

  /// Under the title of the settings category Appearance.
  ///
  /// In en, this message translates to:
  /// **'Theme, colours, fonts and the size of the interface. Changes apply at once.'**
  String get settingsAppearanceDescription;

  /// Under the title of the settings category Tabs.
  ///
  /// In en, this message translates to:
  /// **'Where the tabs stand.'**
  String get settingsTabsDescription;

  /// Under the title of the settings category Data views.
  ///
  /// In en, this message translates to:
  /// **'How the data grid shows rows.'**
  String get settingsDataViewsDescription;

  /// Under the title of the settings category SQL editor.
  ///
  /// In en, this message translates to:
  /// **'Font of the SQL editor.'**
  String get settingsEditorDescription;

  /// Under the title of the settings category Keymap.
  ///
  /// In en, this message translates to:
  /// **'The keys of every command. A command can have several; press one in the search to find its command.'**
  String get settingsKeymapDescription;

  /// Under the title of the settings category Backup.
  ///
  /// In en, this message translates to:
  /// **'Your settings in a file of their own, to keep or to take to another computer.'**
  String get settingsBackupDescription;

  /// Under the title of the settings category Privacy.
  ///
  /// In en, this message translates to:
  /// **'What the app keeps on your computer and what it sends.'**
  String get settingsPrivacyDescription;

  /// Under the title of the settings category About.
  ///
  /// In en, this message translates to:
  /// **'The version, its updates and where to tell about a problem.'**
  String get settingsAboutDescription;

  /// Chip beside a setting whose value differs from its default; a click resets it.
  ///
  /// In en, this message translates to:
  /// **'changed'**
  String get settingChanged;

  /// Tooltip of the chip of a changed setting.
  ///
  /// In en, this message translates to:
  /// **'Back to the default'**
  String get settingResetTooltip;

  /// Note at the bottom of the settings categories.
  ///
  /// In en, this message translates to:
  /// **'Changed settings are marked; each mark gives the default back.'**
  String get settingsChangedNote;

  /// Button that resets every changed setting.
  ///
  /// In en, this message translates to:
  /// **'Reset all'**
  String get settingsResetAll;

  /// Title of the dialog that confirms resetting the changed settings.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Reset 1 setting to its default?} other{Reset {count} settings to their defaults?}}'**
  String settingsResetAllTitle(int count);

  /// Warning of the dialog that confirms resetting the changed settings.
  ///
  /// In en, this message translates to:
  /// **'The values you chose for them are lost.'**
  String get settingsResetAllWarning;

  /// The side panel's Structure tab: how many columns the table has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 column} other{{count} columns}}'**
  String columnCount(int count);

  /// Tooltip of the key mark of a primary key column.
  ///
  /// In en, this message translates to:
  /// **'Primary key'**
  String get primaryKeyTooltip;

  /// Tooltip of the link mark of a foreign key column.
  ///
  /// In en, this message translates to:
  /// **'Foreign key'**
  String get foreignKeyTooltip;

  /// The side panel's Relations tab of a table without foreign keys, which no other table's foreign key points to either.
  ///
  /// In en, this message translates to:
  /// **'No table refers to this one, and it refers to none.'**
  String get noRelations;

  /// Title of the foreign keys in the side panel's Relations tab.
  ///
  /// In en, this message translates to:
  /// **'References'**
  String get referencesTitle;

  /// Title of the foreign keys of other tables that point at this table, in the side panel's Relations tab.
  ///
  /// In en, this message translates to:
  /// **'Referenced by'**
  String get referencedByTitle;

  /// Tab of the side panel beside a table's rows: its columns and indexes.
  ///
  /// In en, this message translates to:
  /// **'Structure'**
  String get structureTitle;

  /// Tab of the side panel beside a table's rows: the tables its foreign keys point to, and those whose foreign keys point at it.
  ///
  /// In en, this message translates to:
  /// **'Relations'**
  String get relationsTitle;

  /// Beside the arrow keys under the global search.
  ///
  /// In en, this message translates to:
  /// **'select'**
  String get searchKeySelect;

  /// Beside Enter under the global search.
  ///
  /// In en, this message translates to:
  /// **'open'**
  String get searchKeyOpen;

  /// Beside Tab under the global search.
  ///
  /// In en, this message translates to:
  /// **'next category'**
  String get searchKeyNextCategory;

  /// Menu item of a table in the tree: shows it over the folders of its data source.
  ///
  /// In en, this message translates to:
  /// **'Pin to the top'**
  String get actionPinTable;

  /// Menu item of a pinned table in the tree.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get actionUnpinTable;

  /// Title of the setting that confirms a table's changes before they are submitted.
  ///
  /// In en, this message translates to:
  /// **'Confirm before submitting'**
  String get settingConfirmSubmitTitle;

  /// Description of the setting that confirms a table's changes before they are submitted.
  ///
  /// In en, this message translates to:
  /// **'Shows the statements that write a table\'s changes before they run.'**
  String get settingConfirmSubmitDescription;

  /// Comma-separated words that find the setting; never shown.
  ///
  /// In en, this message translates to:
  /// **'save,commit,sql,preview,confirm'**
  String get settingConfirmSubmitKeywords;

  /// Title of the dialog that shows the statements of a table's changes before they run.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Run 1 statement?} other{Run {count} statements?}}'**
  String confirmSubmitTitle(int count);

  /// Warning of the dialog that shows the statements of a table's changes.
  ///
  /// In en, this message translates to:
  /// **'They write the changes to the database.'**
  String get confirmSubmitWarning;

  /// A menu of the title bar.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get menuFile;

  /// A menu of the title bar.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get menuEdit;

  /// A menu of the title bar.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get menuView;

  /// A menu of the title bar.
  ///
  /// In en, this message translates to:
  /// **'Query'**
  String get menuQuery;

  /// A menu of the title bar.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get menuWindow;

  /// A category of the settings: the database tree.
  ///
  /// In en, this message translates to:
  /// **'Database tree'**
  String get settingsCategoryExplorer;

  /// Under the title of the settings category Database tree.
  ///
  /// In en, this message translates to:
  /// **'How the tree on the left shows the data sources and what they hold.'**
  String get settingsExplorerDescription;

  /// Title of the setting that groups the tree's tables by the start of their names.
  ///
  /// In en, this message translates to:
  /// **'Group tables by prefix'**
  String get settingGroupTablesTitle;

  /// Description of the setting that groups the tree's tables by the start of their names.
  ///
  /// In en, this message translates to:
  /// **'A folder of 30 tables or more groups those whose names start alike, such as members_….'**
  String get settingGroupTablesDescription;

  /// Comma-separated words that find the setting; never shown.
  ///
  /// In en, this message translates to:
  /// **'prefix,group,folder,tree,tables'**
  String get settingGroupTablesKeywords;

  /// Title of the setting that titles each data source's tabs in the tab column.
  ///
  /// In en, this message translates to:
  /// **'Group tabs by data source'**
  String get settingGroupTabsTitle;

  /// Description of the setting that titles each data source's tabs in the tab column.
  ///
  /// In en, this message translates to:
  /// **'Each data source\'s run of tabs in the column has its name over it.'**
  String get settingGroupTabsDescription;

  /// Comma-separated words that find the setting; never shown.
  ///
  /// In en, this message translates to:
  /// **'group,data source,connection,tabs,column,title'**
  String get settingGroupTabsKeywords;

  /// Why the setting of grouping tabs by data source is off: the tabs are on top.
  ///
  /// In en, this message translates to:
  /// **'Only for tabs in a column on the right: set Tab placement to Right.'**
  String get settingGroupTabsOnlyInColumn;

  /// No description provided for @settingWindowButtonsTitle.
  ///
  /// In en, this message translates to:
  /// **'Window buttons'**
  String get settingWindowButtonsTitle;

  /// No description provided for @settingWindowButtonsDescription.
  ///
  /// In en, this message translates to:
  /// **'The buttons in the title bar. Under a tiling window manager windows are seldom minimized or maximized, and Close may be the only one needed.'**
  String get settingWindowButtonsDescription;

  /// Comma-separated search words, see settingLanguageKeywords.
  ///
  /// In en, this message translates to:
  /// **'title bar, minimize, maximize, close, hide, tiling, window manager, niri, sway, hyprland'**
  String get settingWindowButtonsKeywords;

  /// Why the window buttons setting is off: the desktop, not the app, draws the title bar.
  ///
  /// In en, this message translates to:
  /// **'The desktop draws this window\'s title bar and its buttons.'**
  String get settingWindowButtonsDesktopBar;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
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
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'pl':
      return AppLocalizationsPl();
    case 'pt':
      return AppLocalizationsPt();
    case 'ru':
      return AppLocalizationsRu();
    case 'tr':
      return AppLocalizationsTr();
    case 'uk':
      return AppLocalizationsUk();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
