// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get settingsCategoryAppearance => 'Apparence';

  @override
  String get settingsCategoryTabs => 'Onglets';

  @override
  String get settingsCategoryDataViews => 'Vues de données';

  @override
  String get settingsCategoryEditor => 'Éditeur SQL';

  @override
  String get systemDefault => 'Par défaut du système';

  @override
  String get settingLanguageTitle => 'Langue';

  @override
  String get settingLanguageDescription =>
      'La langue de l’interface. Par défaut du système suit la langue du bureau.';

  @override
  String get settingLanguageKeywords =>
      'langue, traduction, localisation, paramètres régionaux, langue de l’interface';

  @override
  String get settingThemeTitle => 'Thème';

  @override
  String get settingThemeDescription =>
      'Couleurs claires ou sombres, ou celles du système.';

  @override
  String get settingThemeKeywords =>
      'couleur, mode sombre, nuit, schéma de couleurs, apparence';

  @override
  String get themeModeSystem => 'Système';

  @override
  String get themeModeLight => 'Clair';

  @override
  String get themeModeDark => 'Sombre';

  @override
  String get settingLightSchemeTitle => 'Jeu de couleurs clair';

  @override
  String get settingLightSchemeDescription =>
      'Couleurs de l’interface, de la grille de données et de l’éditeur SQL dans le thème clair.';

  @override
  String get settingDarkSchemeTitle => 'Jeu de couleurs sombre';

  @override
  String get settingDarkSchemeDescription =>
      'Couleurs de l’interface, de la grille de données et de l’éditeur SQL dans le thème sombre.';

  @override
  String get settingSchemeKeywords =>
      'couleur, palette, syntaxe, coloration, coloration syntaxique, surlignage';

  @override
  String get settingHighContrastTitle => 'Contraste élevé';

  @override
  String get settingHighContrastDescription =>
      'Augmente le contraste du texte, des lignes et des couleurs de syntaxe dans les deux jeux de couleurs.';

  @override
  String get settingHighContrastKeywords =>
      'contraste, accessibilité, a11y, lisibilité, couleur';

  @override
  String get settingInterfaceFontTitle => 'Police de l’interface';

  @override
  String get settingInterfaceFontDescription =>
      'Panneaux, onglets, menus et boîtes de dialogue. Par défaut Inter, fourni avec l\'application.';

  @override
  String get settingFontKeywords => 'police, fonte, famille, caractères, texte';

  @override
  String get settingInterfaceFontSizeTitle => 'Taille de police de l’interface';

  @override
  String settingInterfaceFontSizeDescription(int min, int max) {
    return 'Panneaux, onglets, menus et boîtes de dialogue, de $min à $max ; les tables et l’éditeur SQL ont la leur.';
  }

  @override
  String get settingFontSizeKeywords =>
      'texte, police, points, taille, plus grand, plus petit';

  @override
  String get settingInterfaceScaleTitle => 'Échelle de l’interface';

  @override
  String get settingInterfaceScaleDescription =>
      'La taille de toute l’interface.';

  @override
  String settingInterfaceScaleDescriptionWithKeys(
    String zoomIn,
    String zoomOut,
    String reset,
  ) {
    return 'La taille de toute l’interface. $zoomIn et $zoomOut zooment, $reset réinitialise.';
  }

  @override
  String get settingInterfaceScaleKeywords =>
      'zoom, agrandir, loupe, échelle, dpi, plus grand, plus petit';

  @override
  String get settingTabPlacementTitle => 'Position des onglets';

  @override
  String get settingTabPlacementDescription =>
      'Une rangée d’onglets au-dessus de l’onglet ouvert, ou une colonne redimensionnable à droite.';

  @override
  String get settingTabPlacementKeywords =>
      'position, disposition, côté, vertical, horizontal';

  @override
  String get tabPlacementTop => 'En haut';

  @override
  String get tabPlacementRight => 'À droite';

  @override
  String get settingGridFontTitle => 'Police';

  @override
  String get settingGridFontDescription =>
      'Texte de la grille de données. Par défaut JetBrains Mono, fourni avec l\'application.';

  @override
  String get settingGridFontKeywords => 'grille, table, tableau, données';

  @override
  String get settingGridFontSizeTitle => 'Taille de police';

  @override
  String settingGridFontSizeDescription(int min, int max) {
    return 'Texte de la grille de données, de $min à $max ; l’éditeur SQL utilise un point de plus.';
  }

  @override
  String get settingRowHeightTitle => 'Hauteur de ligne';

  @override
  String get settingRowHeightDescription =>
      'La hauteur d’une ligne de la grille de données, en pixels logiques ; jamais moins que ce qu’exige la taille de police.';

  @override
  String get settingRowHeightKeywords =>
      'ligne, espacement, interligne, densité, compact';

  @override
  String get settingPageSizeTitle => 'Taille de page';

  @override
  String get settingPageSizeDescription =>
      'Lignes qu’une requête récupère avant de faire une pause ; un onglet de table peut choisir la sienne.';

  @override
  String get settingPageSizeKeywords =>
      'limite, récupérer, pagination, pages, résultats';

  @override
  String get pageSizeAll => 'Tout';

  @override
  String get settingEditorFontTitle => 'Police';

  @override
  String get settingEditorFontDescription =>
      'L\'éditeur SQL et le SQL ailleurs : filtres, DDL, valeurs. Par défaut JetBrains Mono, fourni avec l\'application.';

  @override
  String get settingEditorFontKeywords =>
      'console, code, chasse fixe, monospace, éditeur';

  @override
  String get settingSoftWrapTitle => 'Renvoyer les longues lignes à la ligne';

  @override
  String get settingSoftWrapDescription =>
      'Une ligne trop longue pour l’éditeur SQL continue en dessous ; désactivé, l’éditeur défile horizontalement et sa barre de défilement reste exacte dans les longs scripts.';

  @override
  String get settingSoftWrapKeywords =>
      'retour à la ligne, renvoi, longues lignes';

  @override
  String get settingInlineHintsTitle =>
      'Afficher les noms dans les instructions';

  @override
  String get settingInlineHintsDescription =>
      'Affiche dans l’éditeur SQL, devant une valeur, la colonne où elle va, et devant un littéral, le paramètre pour lequel il est passé.';

  @override
  String get settingInlineHintsKeywords =>
      'indications, astuces, noms de paramètres, noms de colonnes, insert';

  @override
  String settingsNoMatch(String query) {
    return 'Aucun paramètre ne correspond à « $query »';
  }

  @override
  String get settingsSearchHint => 'Rechercher dans les paramètres';

  @override
  String get clearSearchTooltip => 'Effacer (Esc)';

  @override
  String get fontSearchHint => 'Rechercher des polices';

  @override
  String get fontListFailed => 'Impossible de lister les polices installées.';

  @override
  String get fontNoMatch => 'Aucune police ne correspond.';

  @override
  String get tabSearchHint => 'Rechercher des onglets';

  @override
  String get noTabsHint =>
      'Double-cliquez sur une source de données pour ouvrir une console, ou sur une table pour voir ses données';

  @override
  String get settingsButtonTooltip => 'Paramètres';

  @override
  String get hideSettingsCategoriesTooltip => 'Masquer les catégories';

  @override
  String get showSettingsCategoriesTooltip => 'Afficher les catégories';

  @override
  String get allTabsTooltip => 'Tous les onglets';

  @override
  String get noMatchingTabs => 'Aucun onglet ne correspond';

  @override
  String get closeTabTooltip => 'Fermer';

  @override
  String get fileTypeAll => 'Tous les fichiers';

  @override
  String get fileTypeSqlite => 'Bases de données SQLite';

  @override
  String get fileTypeAccess => 'Bases de données Microsoft Access';

  @override
  String get flatpakFolderNotAllowed =>
      'SQLite a besoin du dossier de ce fichier et Flatpak ne permet pas à Rosebase de l’ouvrir. Autorisez le dossier dans un terminal et redémarrez Rosebase : flatpak override --user --filesystem=<dossier> dev.rosebase.rosebase';

  @override
  String get cancel => 'Annuler';

  @override
  String get close => 'Fermer';

  @override
  String get copy => 'Copier';

  @override
  String get editorCut => 'Couper';

  @override
  String get editorPaste => 'Coller';

  @override
  String get editorUndo => 'Annuler';

  @override
  String get editorRedo => 'Rétablir';

  @override
  String get save => 'Enregistrer';

  @override
  String get search => 'Rechercher';

  @override
  String get renameDataSourceTitle => 'Renommer la source de données';

  @override
  String get rename => 'Renommer';

  @override
  String get addDataSourceTooltip => 'Ajouter une source de données';

  @override
  String addServerSource(String driver) {
    return '$driver…';
  }

  @override
  String addFileSource(String driver) {
    return 'Fichier $driver…';
  }

  @override
  String get openSqliteFile => 'Ouvrir un fichier de base de données…';

  @override
  String get treeSearchHint => 'Rechercher dans la base';

  @override
  String get treeNoTables => 'Aucune table';

  @override
  String get treeTables => 'tables';

  @override
  String get treeViews => 'vues';

  @override
  String get treeRoutines => 'routines';

  @override
  String get treeIndexes => 'index';

  @override
  String get treeNotNull => 'not null';

  @override
  String get treeUniqueIndex => 'unique';

  @override
  String get loading => 'Chargement…';

  @override
  String get chooseSchemasTooltip => 'Choisir les schémas à afficher';

  @override
  String get chooseDatabasesTooltip =>
      'Choisir les bases de données à afficher';

  @override
  String shownOfAll(int shown, int all) {
    return '$shown sur $all';
  }

  @override
  String get actionOpenConsole => 'Ouvrir une console';

  @override
  String get actionRefresh => 'Actualiser';

  @override
  String get actionEdit => 'Modifier…';

  @override
  String get actionRename => 'Renommer…';

  @override
  String get actionRemove => 'Supprimer';

  @override
  String get actionOpenData => 'Ouvrir les données';

  @override
  String get shownSchemas => 'Schémas affichés';

  @override
  String get allSchemas => 'Tous les schémas';

  @override
  String get shownDatabases => 'Bases de données affichées';

  @override
  String get allDatabases => 'Toutes les bases de données';

  @override
  String fillIn(String fields) {
    return 'À remplir : $fields';
  }

  @override
  String connectedTo(String driver, String version) {
    return 'Connecté · $driver $version';
  }

  @override
  String keyringSaveFailed(String error) {
    return 'Impossible d’enregistrer le mot de passe dans le trousseau : $error';
  }

  @override
  String editSourceTitle(String driver) {
    return 'Modifier la source $driver';
  }

  @override
  String newSourceTitle(String driver) {
    return 'Nouvelle source $driver';
  }

  @override
  String get fieldName => 'Nom';

  @override
  String get fieldHost => 'Hôte';

  @override
  String get fieldPort => 'Port';

  @override
  String get fieldDatabase => 'Base de données';

  @override
  String get fieldUser => 'Utilisateur';

  @override
  String get fieldPassword => 'Mot de passe';

  @override
  String get fieldDefaultSchema => 'Schéma par défaut';

  @override
  String get fieldTls => 'TLS';

  @override
  String get noDatabaseHint => 'aucune : préfixer les tables par leur base';

  @override
  String get passwordUnchangedHint => 'inchangé';

  @override
  String get passwordInKeyring =>
      'Le mot de passe est conservé dans le trousseau du bureau.';

  @override
  String get testConnection => 'Tester la connexion';

  @override
  String copiedTruncated(String size, int rows) {
    return 'Les $size premières cellules de $rows lignes ont été copiées : la sélection dépasse la limite de copie';
  }

  @override
  String copiedCells(String size) {
    return '$size cellules copiées';
  }

  @override
  String get connecting => 'Connexion…';

  @override
  String cannotOpen(String name, String error) {
    return 'Impossible d’ouvrir $name : $error';
  }

  @override
  String get running => 'Exécution…';

  @override
  String get noResultSet => 'La requête n’a renvoyé aucun jeu de résultats';

  @override
  String runQueryHint(String shortcut) {
    return 'Exécutez une requête avec $shortcut';
  }

  @override
  String get noRows => 'Aucune ligne';

  @override
  String get noRowsMatchFilter => 'Aucune ligne ne correspond au filtre';

  @override
  String rowCount(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'lignes',
      one: 'ligne',
    );
    return '$rows $_temp0';
  }

  @override
  String rowsAffected(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'lignes affectées',
      one: 'ligne affectée',
    );
    return '$rows $_temp0';
  }

  @override
  String milliseconds(int ms) {
    return '$ms ms';
  }

  @override
  String get valuePanelTooltip => 'Panneau de valeur (Shift+Enter)';

  @override
  String get viewOptionsTooltip => 'Options d\'affichage';

  @override
  String get viewTranspose => 'Transposer';

  @override
  String errorPosition(int line, int column) {
    return 'ligne $line, colonne $column';
  }

  @override
  String get error => 'Erreur';

  @override
  String errorAt(String position) {
    return 'Erreur à $position';
  }

  @override
  String cannotCount(String error) {
    return 'Impossible de compter : $error';
  }

  @override
  String get fileTypeDelimited => 'Fichiers CSV et TSV';

  @override
  String cannotRead(String path, String reason) {
    return 'Impossible de lire $path : $reason';
  }

  @override
  String get csvUnclosedQuote => 'un champ entre guillemets n’est pas fermé';

  @override
  String get csvQuoteInUnquotedField =>
      'un guillemet dans un champ sans guillemets';

  @override
  String get csvTextAfterQuotedField =>
      'du texte après un champ entre guillemets';

  @override
  String fileIsEmpty(String path) {
    return '$path est vide';
  }

  @override
  String noSuchColumns(String table, String columns) {
    return 'Colonnes absentes de $table : $columns';
  }

  @override
  String importFieldCountMismatch(int row, int fields, int header) {
    return 'La ligne $row a $fields champs, l’en-tête $header';
  }

  @override
  String importedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes ajoutées',
      one: '$count ligne ajoutée',
    );
    return '$_temp0 : soumettez-les pour les écrire dans la table';
  }

  @override
  String get submitBeforeSorting =>
      'Soumettez ou annulez les modifications pour trier les lignes';

  @override
  String get zeroRows => '0 ligne';

  @override
  String get ofCounting => 'sur …';

  @override
  String ofTotal(String total) {
    return 'sur $total';
  }

  @override
  String ofAtLeast(String total) {
    return 'sur $total+';
  }

  @override
  String get changesNotWritten => 'Les modifications n’ont pas été écrites';

  @override
  String intervalMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String intervalSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get firstPage => 'Première page';

  @override
  String get previousPage => 'Page précédente';

  @override
  String get nextPage => 'Page suivante';

  @override
  String get lastPage => 'Dernière page';

  @override
  String get pageSize => 'Taille de page';

  @override
  String get countRows => 'Compter les lignes';

  @override
  String get reloadTooltip => 'Recharger';

  @override
  String get autoRefresh => 'Actualisation auto';

  @override
  String autoRefreshEvery(String interval) {
    return 'Actualisation auto toutes les $interval';
  }

  @override
  String get autoRefreshOff => 'Désactivée';

  @override
  String everyInterval(String interval) {
    return 'Toutes les $interval';
  }

  @override
  String get stopTooltip => 'Arrêter';

  @override
  String get addRowTooltip => 'Ajouter une ligne';

  @override
  String get deleteRowsTooltip =>
      'Supprimer ou restaurer les lignes sélectionnées';

  @override
  String get revertTooltip => 'Annuler les modifications';

  @override
  String get previewChangesTooltip => 'Aperçu des modifications';

  @override
  String get tablePanelChanges => 'Modifications';

  @override
  String queryConsoleTitle(String table) {
    return '$table : console';
  }

  @override
  String get toConsole => 'Vers la console';

  @override
  String get toConsoleTooltip =>
      'Ajoute la requête à la fin de la console de la table';

  @override
  String get submitTooltip => 'Soumettre';

  @override
  String get transactionAuto => 'Tx : Auto';

  @override
  String get transactionManual => 'Tx : Manuel';

  @override
  String get commit => 'Commit';

  @override
  String get rollback => 'Rollback';

  @override
  String get importTooltip =>
      'Importer des lignes depuis un fichier CSV ou TSV';

  @override
  String get blockedDefinitionLoading =>
      'Lecture de la définition de la table…';

  @override
  String blockedDefinitionUnreadable(String error) {
    return 'Impossible de lire la définition de la table : $error';
  }

  @override
  String get blockedNoPrimaryKey =>
      'La table n’a ni clé primaire ni colonne permettant de retrouver une ligne, l’édition est donc désactivée.';

  @override
  String get rowsFoundByValues =>
      'La table n’a pas de clé primaire : une ligne est retrouvée par toutes ses valeurs. Une modification qui touche plusieurs lignes identiques est refusée.';

  @override
  String blockedKeyColumnsMissing(String columns) {
    return 'Il manque au résultat la colonne clé $columns.';
  }

  @override
  String rowCountMismatch(String statement, int changed) {
    return '$statement\na modifié $changed lignes au lieu d’une, rien n’a donc été écrit. La ligne a peut-être changé depuis sa lecture : rechargez et réessayez.';
  }

  @override
  String get refusedNotConnected => 'Non connecté';

  @override
  String get refusedQueryRunning => 'Une requête est en cours';

  @override
  String get runStatementTooltip => 'Exécuter l’instruction sous le curseur';

  @override
  String get runAllTooltip => 'Exécuter toutes les instructions';

  @override
  String get historyTooltip => 'Historique des requêtes';

  @override
  String get historyEmpty =>
      'Aucune requête exécutée sur cette source de données pour l’instant';

  @override
  String get historyEmptyTab => 'Aucune requête exécutée dans cet onglet';

  @override
  String get nothingMatches => 'Aucune correspondance';

  @override
  String get insert => 'Insérer';

  @override
  String get valueTitle => 'Valeur';

  @override
  String get recordTitle => 'Enregistrement';

  @override
  String get openInValueTab => 'Ouvrir dans l’onglet Valeur';

  @override
  String get selectCell => 'Sélectionnez une cellule';

  @override
  String valueSubtitle(String type, int row) {
    return '$type · ligne $row';
  }

  @override
  String characterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count caractères',
      one: '$count caractère',
    );
    return '$_temp0';
  }

  @override
  String showingFirst(int count) {
    return 'affichage des $count premiers';
  }

  @override
  String get formatJson => 'Formater le JSON';

  @override
  String get rawValue => 'Brut';

  @override
  String cannotSave(String reason) {
    return 'Impossible d’enregistrer : $reason';
  }

  @override
  String overwriteTitle(String name) {
    return 'Remplacer $name ?';
  }

  @override
  String get overwriteWarning =>
      'Le fichier existe déjà. Son contenu sera perdu.';

  @override
  String get actionReplace => 'Remplacer';

  @override
  String savedRows(int count, String path) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes enregistrées',
      one: '$count ligne enregistrée',
    );
    return '$_temp0 dans $path';
  }

  @override
  String get export => 'Exporter';

  @override
  String get exportSqlInserts => 'Instructions SQL INSERT';

  @override
  String get pickerToggleTooltip =>
      'Afficher ou masquer le sélecteur (Alt+Down)';

  @override
  String get pickerNow => 'Maintenant';

  @override
  String get pickerToday => 'Aujourd’hui';

  @override
  String get pickerCloseTooltip =>
      'Fermer le sélecteur et saisir la valeur (Esc)';

  @override
  String get previousMonth => 'Mois précédent';

  @override
  String get nextMonth => 'Mois suivant';

  @override
  String get previousYear => 'Année précédente';

  @override
  String get nextYear => 'Année suivante';

  @override
  String get earlierYears => 'Années antérieures';

  @override
  String get laterYears => 'Années ultérieures';

  @override
  String get chooseMonth => 'Choisir un mois';

  @override
  String get chooseYear => 'Choisir une année';

  @override
  String get settingsTabTitle => 'Paramètres';

  @override
  String get keyringDismissed => 'la demande du trousseau a été fermée';

  @override
  String get defaultSchemaTag => 'par défaut';

  @override
  String get monospaceTag => 'mono';

  @override
  String get settingsCategoryKeymap => 'Raccourcis clavier';

  @override
  String get keymapKeywords =>
      'raccourci, raccourci clavier, touche, combinaison de touches, clavier';

  @override
  String actionWithShortcut(String action, String shortcut) {
    return '$action ($shortcut)';
  }

  @override
  String get runQueryHintNoShortcut => 'Exécutez une requête avec le bouton ▶';

  @override
  String get noShortcut => 'Aucun raccourci';

  @override
  String get addShortcutTooltip => 'Ajouter un raccourci';

  @override
  String removeShortcutTooltip(String shortcut) {
    return 'Retirer $shortcut';
  }

  @override
  String get resetShortcutsTooltip => 'Rétablir les raccourcis par défaut';

  @override
  String get pressShortcut => 'Appuyez sur un raccourci…';

  @override
  String shortcutNeedsModifier(
    String shortcut,
    String control,
    String alt,
    String meta,
  ) {
    return '$shortcut demande $control, $alt ou $meta';
  }

  @override
  String shortcutTaken(String shortcut, String command) {
    return '$shortcut est déjà attribué à « $command ».';
  }

  @override
  String get reassignShortcut => 'Réattribuer';

  @override
  String get findByShortcutTooltip => 'Trouver une action par son raccourci';

  @override
  String shortcutNotBound(String shortcut) {
    return 'Aucune action n’utilise $shortcut';
  }

  @override
  String get commandOpenFileTitle => 'Ouvrir un fichier';

  @override
  String get commandOpenFileDescription =>
      'Demande un fichier de base de données à ajouter comme source de données, ou un fichier SQL à modifier dans une console.';

  @override
  String get commandGlobalSearchTitle => 'Rechercher partout';

  @override
  String get commandGlobalSearchDescription =>
      'Trouve les sources de données, les tables et colonnes déjà lues, les onglets ouverts et les paramètres.';

  @override
  String get commandNewConsoleTitle => 'Nouvelle console';

  @override
  String get commandNewConsoleDescription =>
      'Ouvre une console sur la source de données de l’onglet actuel.';

  @override
  String get commandSaveFileTitle => 'Enregistrer';

  @override
  String get commandSaveFileDescription =>
      'Enregistre le texte de la console dans son fichier SQL, ou demande où l’enregistrer.';

  @override
  String get commandSaveFileAsTitle => 'Enregistrer sous';

  @override
  String get commandSaveFileAsDescription =>
      'Enregistre le texte de la console dans un nouveau fichier SQL, que la console modifie ensuite.';

  @override
  String get fileTypeSql => 'Fichiers SQL';

  @override
  String get unsavedChanges => 'Modifications non enregistrées';

  @override
  String get closeUnsavedTitle => 'Fermer sans enregistrer ?';

  @override
  String get closeUnsavedWarning =>
      'Les modifications non enregistrées de ces fichiers seront perdues :';

  @override
  String get sqlFileNeedsSource =>
      'Ajoutez d’abord une source de données : un fichier SQL s’ouvre dans une console sur celle-ci.';

  @override
  String get dropFilesHint =>
      'Déposez un fichier SQL ou un fichier de base de données pour l’ouvrir';

  @override
  String get commandCloseTabTitle => 'Fermer l’onglet';

  @override
  String get commandCloseTabDescription => 'Ferme l’onglet actuel.';

  @override
  String get commandNextTabTitle => 'Onglet suivant';

  @override
  String get commandNextTabDescription => 'Passe à l’onglet suivant.';

  @override
  String get commandPreviousTabTitle => 'Onglet précédent';

  @override
  String get commandPreviousTabDescription => 'Passe à l’onglet précédent.';

  @override
  String get commandRunQueryTitle => 'Exécuter';

  @override
  String get commandRunQueryDescription =>
      'Exécute l’instruction sous le curseur. Dans un onglet de table, soumet les modifications en attente ou recharge les lignes.';

  @override
  String get commandRunScriptTitle => 'Tout exécuter';

  @override
  String get commandRunScriptDescription =>
      'Exécute toutes les instructions de la console.';

  @override
  String get commandStopQueryTitle => 'Arrêter';

  @override
  String get commandStopQueryDescription => 'Arrête la requête en cours.';

  @override
  String get commandOpenHistoryTitle => 'Historique des requêtes';

  @override
  String get commandOpenHistoryDescription =>
      'Affiche les requêtes exécutées dans la console.';

  @override
  String get commandRefreshSchemaTitle => 'Actualiser l’arbre de la base';

  @override
  String get commandRefreshSchemaDescription =>
      'Recharge l’arbre de la source de données de l’onglet actuel.';

  @override
  String get commandToggleSoftWrapTitle =>
      'Activer ou désactiver le retour à la ligne';

  @override
  String get commandToggleSoftWrapDescription =>
      'Renvoie à la ligne les longues lignes de l’éditeur SQL, ou le fait défiler horizontalement.';

  @override
  String get commandFormatSqlTitle => 'Mettre en forme le SQL';

  @override
  String get commandFormatSqlDescription =>
      'Met en page la sélection, ou tout le texte de la console, pour la lecture : clauses sur leurs propres lignes, listes à un élément par ligne.';

  @override
  String get commandCompactSqlTitle => 'Compacter le SQL';

  @override
  String get commandCompactSqlDescription =>
      'Met chaque instruction de la sélection, ou de tout le texte de la console, sur une ligne.';

  @override
  String get commandExplainPlanTitle => 'Plan d’exécution';

  @override
  String get commandExplainPlanDescription =>
      'Montre comment la base de données exécuterait la sélection ou l’instruction au curseur.';

  @override
  String get consoleNoDatabaseWarning =>
      'Les noms de table sans schéma ne seront pas trouvés';

  @override
  String get runThisStatement => 'Exécuter cette instruction';

  @override
  String editorLineColumn(int line, int column) {
    return 'Ligne $line, col $column';
  }

  @override
  String editorStatementOf(int index, int count, String kind) {
    return 'Instruction $index sur $count · $kind';
  }

  @override
  String get commandOpenSettingsTitle => 'Paramètres';

  @override
  String get commandOpenSettingsDescription => 'Ouvre les paramètres.';

  @override
  String get commandNextBlockTitle => 'Bloc suivant';

  @override
  String get commandNextBlockDescription =>
      'Donne le clavier à la partie suivante de la fenêtre : l’arborescence des bases, les onglets, la barre d’outils, l’éditeur, la grille.';

  @override
  String get commandPreviousBlockTitle => 'Bloc précédent';

  @override
  String get commandPreviousBlockDescription =>
      'Donne le clavier à la partie précédente de la fenêtre.';

  @override
  String get commandGoToExplorerTitle => 'Aller à l’arborescence des bases';

  @override
  String get commandGoToExplorerDescription =>
      'Donne le clavier à l’arborescence des bases, en l’affichant si elle est masquée.';

  @override
  String get commandGoToTabsTitle => 'Aller aux onglets';

  @override
  String get commandGoToTabsDescription =>
      'Donne le clavier à la liste des onglets : les flèches changent d’onglet, la saisie les recherche, Entrée entre dans l’onglet.';

  @override
  String get commandGoToToolbarTitle => 'Aller à la barre d’outils';

  @override
  String get commandGoToToolbarDescription =>
      'Donne le clavier au premier bouton au-dessus du contenu de l’onglet ; Tab passe aux boutons suivants.';

  @override
  String get commandGoToEditorTitle => 'Aller à l’éditeur';

  @override
  String get commandGoToEditorDescription =>
      'Donne le clavier à l’éditeur SQL de la console, ou au filtre d’une table.';

  @override
  String get commandGoToGridTitle => 'Aller à la grille';

  @override
  String get commandGoToGridDescription =>
      'Donne le clavier à la grille des lignes.';

  @override
  String get commandZoomInTitle => 'Zoom avant';

  @override
  String get commandZoomInDescription => 'Agrandit toute l’interface.';

  @override
  String get commandZoomOutTitle => 'Zoom arrière';

  @override
  String get commandZoomOutDescription => 'Réduit toute l’interface.';

  @override
  String get commandZoomResetTitle => 'Réinitialiser le zoom';

  @override
  String get commandZoomResetDescription => 'Affiche l’interface à 100 %.';

  @override
  String get commandShowContextMenuTitle => 'Ouvrir le menu contextuel';

  @override
  String get commandShowContextMenuDescription =>
      'Ouvre le menu de l’élément sélectionné, comme un clic droit dessus.';

  @override
  String get commandAddRowTitle => 'Ajouter une ligne';

  @override
  String get commandAddRowDescription =>
      'Ajoute une ligne à la table en cours de modification.';

  @override
  String get commandDeleteRowsTitle => 'Supprimer des lignes';

  @override
  String get commandDeleteRowsDescription =>
      'Marque les lignes sélectionnées pour suppression, ou les restaure.';

  @override
  String get commandSetNullTitle => 'Mettre à NULL';

  @override
  String get commandSetNullDescription =>
      'Met les cellules sélectionnées à NULL.';

  @override
  String get commandRevertChangesTitle => 'Annuler les modifications';

  @override
  String get commandRevertChangesDescription =>
      'Abandonne les modifications en attente de la table.';

  @override
  String get commandSelectAllCellsTitle => 'Sélectionner toutes les cellules';

  @override
  String get commandSelectAllCellsDescription =>
      'Sélectionne toutes les lignes et colonnes de la grille.';

  @override
  String get commandCopyCellsTitle => 'Copier les cellules';

  @override
  String get commandCopyCellsDescription =>
      'Copie les cellules sélectionnées, séparées par des tabulations.';

  @override
  String get commandEditCellTitle => 'Modifier la cellule';

  @override
  String get commandEditCellDescription =>
      'Ouvre l’éditeur sur la cellule active.';

  @override
  String get cellMenuCopyAs => 'Copier en tant que';

  @override
  String get cellMenuFilter => 'Filtrer par valeur';

  @override
  String get cellMenuRevertValues => 'Rétablir les valeurs';

  @override
  String get cellMenuShowValue => 'Afficher la valeur';

  @override
  String cellMenuDuplicateRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dupliquer $count lignes',
      one: 'Dupliquer la ligne',
    );
    return '$_temp0';
  }

  @override
  String cellMenuDeleteRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count lignes',
      one: 'Supprimer la ligne',
    );
    return '$_temp0';
  }

  @override
  String cellMenuRestoreRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Restaurer $count lignes',
      one: 'Restaurer la ligne',
    );
    return '$_temp0';
  }

  @override
  String get columnListTooltip => 'Aller à la colonne';

  @override
  String get columnListSearchHint => 'Rechercher des colonnes';

  @override
  String get columnListPrimaryKey => 'clé primaire';

  @override
  String get globalSearchHint =>
      'Sources de données, tables, colonnes, onglets, paramètres';

  @override
  String get globalSearchPrompt =>
      'Tapez pour rechercher. Tab change de catégorie.';

  @override
  String get nothingFound => 'Aucun résultat';

  @override
  String globalSearchNotSearched(String sources) {
    return 'Non recherchés : $sources. Leurs tables et colonnes sont trouvées une fois leurs schémas lus, par exemple en les ouvrant dans l’arborescence des bases.';
  }

  @override
  String get searchCategoryAll => 'Tout';

  @override
  String get searchCategoryDataSources => 'Sources de données';

  @override
  String get searchCategoryTables => 'Tables';

  @override
  String get searchCategoryColumns => 'Colonnes';

  @override
  String get searchCategoryTabs => 'Onglets ouverts';

  @override
  String get searchCategorySettings => 'Paramètres';

  @override
  String get consoleOutputTab => 'Sortie de la base';

  @override
  String get consoleHistoryTab => 'Historique';

  @override
  String get historyRunAgain => 'Exécuter de nouveau';

  @override
  String get consoleMessagesTab => 'Messages';

  @override
  String get consoleOutputTitle => 'Sortie';

  @override
  String get consoleMaximizeOutput => 'Agrandir la sortie';

  @override
  String get consoleRestoreOutput => 'Rétablir la sortie';

  @override
  String consoleSummary(int count, int ms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instructions',
      one: '1 instruction',
    );
    return '$_temp0 · $ms ms';
  }

  @override
  String consoleSummaryErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erreurs',
      one: '1 erreur',
    );
    return '$_temp0';
  }

  @override
  String consoleRowsMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'lignes',
      one: 'ligne',
    );
    return '$rows $_temp0';
  }

  @override
  String consoleRowsCutMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'lignes',
      one: 'ligne',
    );
    return '$rows premières $_temp0';
  }

  @override
  String get consoleErrorMeta => 'erreur';

  @override
  String consoleRowsChanged(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'lignes modifiées',
      one: 'ligne modifiée',
    );
    return '$rows $_temp0';
  }

  @override
  String get consoleErrorTitle => 'Erreur';

  @override
  String consoleErrorCodeTitle(String code) {
    return 'Erreur $code';
  }

  @override
  String consoleErrorWhere(int index, int line) {
    return 'Instruction $index, ligne $line.';
  }

  @override
  String get consoleErrorBefore =>
      'Les instructions précédentes ont été exécutées.';

  @override
  String consoleGoToLine(int line) {
    return 'Aller à la ligne $line';
  }

  @override
  String get consoleCopyError => 'Copier l’erreur';

  @override
  String get consoleNoMessages => 'Aucun message pour l’instant';

  @override
  String get consoleHintRun => 'exécuter l’instruction au curseur';

  @override
  String get consoleHintRunAll => 'exécuter tout le script';

  @override
  String get consoleHintExplain => 'afficher son plan';

  @override
  String get consoleHintGutterRuns => 'dans la marge exécute une instruction';

  @override
  String get commandToggleOutputTitle => 'Afficher ou masquer la sortie';

  @override
  String get commandToggleOutputDescription =>
      'Masque la sortie sous l’éditeur d’une console, ou l’affiche à nouveau.';

  @override
  String get consoleCutNote =>
      'D’autres instructions ont suivi, donc seule la première page de lignes a été lue : exécutez-la seule pour le reste.';

  @override
  String get consoleHideResults => 'Masquer les résultats';

  @override
  String get consoleShowResults => 'Afficher les résultats';

  @override
  String get historyScopeTab => 'Cet onglet';

  @override
  String get historyScopeDataSource => 'Toute la source de données';

  @override
  String get historyScopeTooltip => 'Quelles requêtes afficher';

  @override
  String get columnMenuCopyName => 'Copier le nom de la colonne';

  @override
  String get columnMenuPin => 'Épingler la colonne';

  @override
  String get columnMenuUnpin => 'Désépingler la colonne';

  @override
  String get columnMenuPinUpTo => 'Épingler les colonnes jusqu\'ici';

  @override
  String get columnMenuUnpinAll => 'Désépingler toutes les colonnes';

  @override
  String get columnMenuHide => 'Masquer la colonne';

  @override
  String get columnMenuHideOthers => 'Masquer les autres colonnes';

  @override
  String get columnMenuShowAll => 'Afficher toutes les colonnes';

  @override
  String get columnMenuFitToWindow => 'Ajuster les colonnes à la fenêtre';

  @override
  String get columnMenuResetWidths => 'Réinitialiser la largeur des colonnes';

  @override
  String get columnMenuSortAscending => 'ORDER BY croissant';

  @override
  String get columnMenuSortDescending => 'ORDER BY décroissant';

  @override
  String get tabMenuClose => 'Fermer';

  @override
  String get tabMenuCloseOthers => 'Fermer les autres onglets';

  @override
  String get tabMenuCloseAll => 'Fermer tous les onglets';

  @override
  String get tabMenuCloseBelow => 'Fermer les onglets en dessous';

  @override
  String get tabMenuCloseRight => 'Fermer les onglets à droite';

  @override
  String get tabMenuCopyReference => 'Copier la référence';

  @override
  String get tabMenuPin => 'Épingler l’onglet';

  @override
  String get tabMenuUnpin => 'Détacher l’onglet';

  @override
  String get tabMenuReopenClosed => 'Rouvrir l’onglet fermé';

  @override
  String get tabMenuExport => 'Exporter les données dans un fichier';

  @override
  String get unpinTabTooltip => 'Détacher';

  @override
  String get commandReopenClosedTabTitle => 'Rouvrir l’onglet fermé';

  @override
  String get commandReopenClosedTabDescription =>
      'Rouvre le dernier onglet fermé.';

  @override
  String get tabMenuUnpinAll => 'Détacher tous les onglets';

  @override
  String get actionModifyTable => 'Modifier la table…';

  @override
  String get actionModifyColumn => 'Modifier la colonne…';

  @override
  String get actionModifyIndex => 'Modifier l’index…';

  @override
  String get actionNew => 'Nouveau';

  @override
  String get actionDrop => 'Supprimer…';

  @override
  String get actionCopyName => 'Copier le nom';

  @override
  String get copyQualifiedName => 'Nom qualifié';

  @override
  String get actionTruncate => 'Vider…';

  @override
  String dropTableTitle(String name) {
    return 'Supprimer la table $name ?';
  }

  @override
  String dropViewTitle(String name) {
    return 'Supprimer la vue $name ?';
  }

  @override
  String truncateTitle(String name) {
    return 'Supprimer toutes les lignes de $name ?';
  }

  @override
  String get dropTableWarning =>
      'La table est supprimée avec toutes ses lignes et ses onglets sont fermés. Cette action est irréversible.';

  @override
  String get dropViewWarning =>
      'La vue est supprimée et ses onglets sont fermés. Cette action est irréversible.';

  @override
  String get truncateWarning =>
      'La table est conservée, toutes ses lignes sont supprimées. Cette action est irréversible.';

  @override
  String get dropCascade =>
      'CASCADE : supprimer aussi tout ce qui en dépend, comme les vues et les clés étrangères';

  @override
  String get truncateCascade =>
      'CASCADE : supprimer aussi toutes les lignes des tables qui y font référence';

  @override
  String get dropConfirm => 'Supprimer';

  @override
  String get truncateConfirm => 'Vider';

  @override
  String removeSourceTitle(String name) {
    return 'Retirer $name ?';
  }

  @override
  String get removeSourceWarning =>
      'La source de données est retirée de la liste avec ses paramètres de connexion et son mot de passe enregistré. La base de données elle-même n’est pas modifiée.';

  @override
  String get consoleSourceTooltip =>
      'Source de données sur laquelle les requêtes s’exécutent';

  @override
  String get consoleWhereTooltip => 'Où s’exécutent les requêtes';

  @override
  String get consoleDatabaseTooltip =>
      'Base de données où s’exécutent les requêtes ; USE dans une requête la change';

  @override
  String get consoleSchemaTooltip =>
      'Schéma où s’exécutent les requêtes ; SET search_path dans une requête le change';

  @override
  String get consoleNoDatabase => 'Aucune base de données';

  @override
  String structureTabTitle(String name) {
    return 'Modifier $name';
  }

  @override
  String get structureFolderColumns => 'colonnes';

  @override
  String get structureFolderKeys => 'clés';

  @override
  String get structureFolderForeignKeys => 'clés étrangères';

  @override
  String get structureFolderIndexes => 'index';

  @override
  String get structureFolderChecks => 'checks';

  @override
  String get structureFolderTriggers => 'triggers';

  @override
  String get structureKindColumn => 'Colonne';

  @override
  String get structureKindKey => 'Clé';

  @override
  String get structureKindForeignKey => 'Clé étrangère';

  @override
  String get structureKindIndex => 'Index';

  @override
  String get structureKindCheck => 'Check';

  @override
  String get structureKindTrigger => 'Trigger';

  @override
  String get structureAdd => 'Ajouter';

  @override
  String get structureRemove => 'Supprimer';

  @override
  String get structureDuplicate => 'Dupliquer';

  @override
  String get structureMoveUp => 'Monter';

  @override
  String get structureMoveDown => 'Descendre';

  @override
  String get structureUnnamed => 'sans nom';

  @override
  String get structureAutoIncrementTag => 'auto-incrément';

  @override
  String get structureName => 'Nom';

  @override
  String get structureComment => 'Commentaire';

  @override
  String get structureEngine => 'Moteur';

  @override
  String get structureCollation => 'Collation';

  @override
  String get structureNextAutoIncrement => 'Prochain auto-incrément';

  @override
  String get structureOptions => 'Options';

  @override
  String get structureDataType => 'Type de données';

  @override
  String get structureNotNull => 'Not null';

  @override
  String get structureAutoIncrement => 'Auto-incrément';

  @override
  String get structureColumnKind => 'Type de colonne';

  @override
  String get structureColumnKindNormal => 'Normale';

  @override
  String get structureColumnKindVirtual => 'Générée, virtuelle';

  @override
  String get structureColumnKindStored => 'Générée, stockée';

  @override
  String get structureDefault => 'Expression par défaut';

  @override
  String get structureExpression => 'Expression';

  @override
  String get structureHidden => 'Masquée';

  @override
  String get structureOnUpdate => 'À la mise à jour';

  @override
  String get structureColumns => 'Colonnes';

  @override
  String get structurePrimaryKey => 'Clé primaire';

  @override
  String get structureUnique => 'Unique';

  @override
  String get structureTargetTable => 'Table cible';

  @override
  String get structureTargetColumns => 'Colonnes cibles';

  @override
  String get structureOnDelete => 'À la suppression';

  @override
  String get structureCondition => 'Condition';

  @override
  String get structureTiming => 'Moment';

  @override
  String get structureEvents => 'Événements';

  @override
  String get structureForEachRow => 'Pour chaque ligne';

  @override
  String get structureBody => 'Corps';

  @override
  String get structureAddColumnTo => 'Ajouter une colonne';

  @override
  String structureRemoveColumnFrom(String column) {
    return 'Retirer $column';
  }

  @override
  String get structurePreview => 'Aperçu';

  @override
  String get structureNoChanges => 'Aucune modification';

  @override
  String get structureExecute => 'Exécuter';

  @override
  String get structureOpenInConsole => 'Ouvrir dans une console';

  @override
  String get structureReset => 'Réinitialiser';

  @override
  String structureConnectFailed(String error) {
    return 'Connexion impossible : $error';
  }

  @override
  String get hintRequired => 'obligatoire';

  @override
  String get hintNone => 'aucun';

  @override
  String get hintDatabaseDefault => 'valeur par défaut de la base';

  @override
  String get hintNamedByDatabase => 'nommé par la base de données';

  @override
  String get hintNoDefault => 'pas de valeur par défaut';

  @override
  String get hintNoPassword => 'pas de mot de passe';

  @override
  String get hintEmptyString => 'chaîne vide';

  @override
  String get structureSearchHint => 'Rechercher dans la structure';

  @override
  String gridSemanticsLabel(int rows, int columns) {
    return 'Lignes : $rows, colonnes : $columns';
  }

  @override
  String gridCellSemantics(int row, String column, String value) {
    return 'Ligne $row, $column : $value';
  }

  @override
  String get settingsCategoryPrivacy => 'Confidentialité';

  @override
  String get settingPrivacyPolicyTitle => 'Politique de confidentialité';

  @override
  String get settingPrivacyPolicyDescription =>
      'Ce que Rosebase conserve sur cet ordinateur et ce qu\'il envoie sur le réseau. La politique est en anglais.';

  @override
  String get settingPrivacyPolicyKeywords =>
      'confidentialité, vie privée, politique, données, données personnelles, télémétrie, suivi, statistiques, journaux, mots de passe, réseau, RGPD';

  @override
  String get readPrivacyPolicy => 'Lire';

  @override
  String get privacyPolicyUnreadable =>
      'La politique n\'a pas pu être lue dans les fichiers de l\'application.';

  @override
  String cannotOpenLink(String url) {
    return 'Le bureau n\'a pas pu ouvrir $url.';
  }

  @override
  String get settingsCategoryAbout => 'À propos';

  @override
  String get settingVersionTitle => 'Version';

  @override
  String get settingVersionDescription =>
      'La version de Rosebase en cours d\'exécution. Copiez-la avec celle du système pour signaler un problème.';

  @override
  String get settingVersionKeywords => 'version, build, publication, à propos';

  @override
  String updateButton(String version) {
    return 'Mettre à jour vers $version';
  }

  @override
  String updateRunningVersion(String version) {
    return 'Vous avez la version $version.';
  }

  @override
  String get updateDownload => 'Télécharger';

  @override
  String get updateReleasePage => 'Page de la version';

  @override
  String get updateHowToAppImage =>
      'Téléchargez la nouvelle AppImage et lancez-la à la place de celle-ci.';

  @override
  String updateHowToDeb(String file) {
    return 'Téléchargez le paquet et installez-le par-dessus celui-ci : `sudo apt install ./$file`';
  }

  @override
  String updateHowToFlatpak(String file) {
    return 'Téléchargez le bundle et installez-le par-dessus celui-ci : `flatpak install ./$file`';
  }

  @override
  String get updateHowToNix =>
      'Rosebase provient d’un flake Nix : mettez à jour son entrée (`nix flake update`) et reconstruisez.';

  @override
  String get updateHowToArchive =>
      'Téléchargez l’archive et décompressez-la à la place de celle-ci.';

  @override
  String get updateHowToMac =>
      'Téléchargez l’image disque et glissez Rosebase dans Applications pour remplacer celle-ci.';

  @override
  String get updateHowToWindows =>
      'Téléchargez le programme d’installation et lancez-le : il remplace cette version.';

  @override
  String get settingUpdatesTitle => 'Mises à jour';

  @override
  String get settingUpdatesDescription =>
      'Rosebase demande à GitHub s’il existe de nouvelles versions au démarrage et une fois par jour, et affiche la plus récente dans son en-tête. Une alpha ou une bêta n’est proposée qu’à ceux qui en utilisent une.';

  @override
  String get settingUpdatesKeywords =>
      'mise à jour, nouvelle version, version, vérifier, télécharger';

  @override
  String get updateUpToDate => 'Ceci est la dernière version.';

  @override
  String get updateCheckFailed =>
      'Impossible de joindre GitHub pour rechercher des mises à jour.';

  @override
  String get updateChecking => 'Recherche de mises à jour…';

  @override
  String get checkForUpdatesNow => 'Vérifier maintenant';

  @override
  String get settingsCategoryBackup => 'Sauvegarde';

  @override
  String get settingSettingsFileTitle => 'Fichier de paramètres';

  @override
  String get settingSettingsFileDescription =>
      'Enregistre les paramètres et les raccourcis clavier dans un fichier, ou les reprend d’un fichier, par exemple enregistré sur un autre ordinateur. Les sources de données, mots de passe, historique des requêtes et onglets ouverts n’y figurent pas.';

  @override
  String get settingSettingsFileKeywords =>
      'exporter, importer, transférer, déplacer, copier, sauvegarde, fichier, raccourcis';

  @override
  String get settingsExport => 'Exporter…';

  @override
  String get settingsImport => 'Importer…';

  @override
  String get settingsRestore => 'Annuler l’import';

  @override
  String get settingsRestored =>
      'Les paramètres d’avant l’import sont rétablis.';

  @override
  String get settingsFileType => 'Paramètres Rosebase';

  @override
  String settingsExported(String path) {
    return 'Paramètres enregistrés dans $path';
  }

  @override
  String get settingsNotSettingsFile =>
      'ce n’est pas un fichier de paramètres de Rosebase';

  @override
  String settingsOtherApp(String app) {
    return 'il contient les paramètres de $app';
  }

  @override
  String settingsNewer(String version) {
    return 'il a été enregistré par Rosebase $version, plus récent que celui-ci : mettez Rosebase à jour pour l’importer';
  }

  @override
  String get settingsSame =>
      'Le fichier contient les paramètres que vous avez déjà.';

  @override
  String get settingsImportTitle => 'Importer les paramètres ?';

  @override
  String get settingsImportWarning =>
      'Vos paramètres actuels sont conservés jusqu’au prochain import : « Annuler l’import » les rétablit.';

  @override
  String get settingsImportConfirm => 'Importer';

  @override
  String get settingsImportChanges => 'Ces paramètres changent :';

  @override
  String get settingsImported => 'Paramètres importés.';

  @override
  String get settingGistTitle => 'GitHub Gist';

  @override
  String get settingGistDescription =>
      'Enregistre le fichier de paramètres dans un gist secret de votre compte GitHub et le restaure depuis celui-ci, par exemple sur un autre ordinateur. Un gist secret n’est ni listé ni trouvable par une recherche, mais quiconque a son lien peut le lire ; il ne contient ni source de données ni mot de passe.';

  @override
  String get settingGistKeywords =>
      'github, gist, sauvegarde, cloud, synchroniser, restaurer, connexion';

  @override
  String get gistSignIn => 'Se connecter à GitHub…';

  @override
  String gistSignedIn(String login) {
    return 'Connecté à GitHub en tant que $login';
  }

  @override
  String get gistSave => 'Enregistrer dans le gist';

  @override
  String get gistRestore => 'Restaurer depuis le gist…';

  @override
  String get gistSignOut => 'Se déconnecter';

  @override
  String get gistSaved => 'Paramètres enregistrés dans votre gist secret.';

  @override
  String get gistEmpty =>
      'Ce compte GitHub n’a pas encore de gist de paramètres : enregistrez-y d’abord.';

  @override
  String gistNotRead(String reason) {
    return 'Le gist ne peut pas être lu : $reason';
  }

  @override
  String get gistFailed => 'Impossible de joindre GitHub. Réessayez plus tard.';

  @override
  String get gistSignInAgain =>
      'GitHub n’accepte plus cette connexion : reconnectez-vous.';

  @override
  String get gistSignedOut =>
      'Déconnecté de GitHub. Le gist reste dans votre compte.';

  @override
  String get gitHubSignInTitle => 'Se connecter à GitHub';

  @override
  String get gitHubSignInSteps =>
      'Ouvrez GitHub et saisissez-y ce code. Rosebase demande seulement à lire et écrire vos gists.';

  @override
  String get gitHubCopyCode => 'Copier le code';

  @override
  String get gitHubOpen => 'Ouvrir GitHub';

  @override
  String get gitHubConnecting => 'Demande d’un code à GitHub…';

  @override
  String get gitHubWaiting => 'En attente de la saisie du code sur GitHub…';

  @override
  String get gitHubDenied => 'La connexion a été refusée sur GitHub.';

  @override
  String get gitHubExpired =>
      'Le code a expiré avant d’être saisi : annulez et reconnectez-vous.';

  @override
  String get updateInstall => 'Installer et redémarrer';

  @override
  String get updateHowToSelf =>
      'Rosebase télécharge la nouvelle version, vérifie qu’elle est bien celle de la publication, la met à la place de celle-ci et redémarre.';

  @override
  String get updateDownloading => 'Téléchargement de la nouvelle version…';

  @override
  String get updateRestarting => 'Redémarrage…';

  @override
  String get updateHowToDownloadSelf =>
      'Rosebase télécharge la nouvelle version dans votre dossier Téléchargements, vérifie qu\'elle est bien celle de la publication et donne la commande qui l\'installe.';

  @override
  String get updateDownloaded =>
      'La nouvelle version est téléchargée et vérifiée. Installez-la avec cette commande dans un terminal, puis redémarrez Rosebase :';

  @override
  String get updateCommandCopied => 'Copié';

  @override
  String get updateDownloadInBrowser => 'Télécharger dans le navigateur';

  @override
  String get updateFailedUnsaved =>
      'Rosebase ne peut pas enregistrer la nouvelle version dans votre dossier Téléchargements. Téléchargez-la dans le navigateur.';

  @override
  String get updateFailedNetwork =>
      'La nouvelle version n’a pas pu être téléchargée. Réessayez ou téléchargez-la vous-même.';

  @override
  String get updateFailedRejected =>
      'Le téléchargement ne correspond pas à la signature de la version : il n’a pas été installé. Téléchargez la nouvelle version depuis la page de la version.';

  @override
  String get updateFailedUnwritable =>
      'Rosebase ne peut pas écrire dans le dossier où il est installé. Téléchargez la nouvelle version vous-même.';

  @override
  String get updateFailedInstall =>
      'La nouvelle version n’a pas pu être installée. Téléchargez-la vous-même.';

  @override
  String get updateFailedRestart =>
      'La nouvelle version est installée : relancez Rosebase pour l’utiliser.';

  @override
  String versionWithBuild(String version, String build) {
    return '$version, build $build';
  }

  @override
  String get copyVersionTooltip => 'Copier la version et le système';

  @override
  String get versionCopied => 'Version et système copiés';

  @override
  String get settingChangelogTitle => 'Journal des modifications';

  @override
  String get settingChangelogDescription =>
      'Ce qui a changé à chaque version, sur GitHub.';

  @override
  String get settingChangelogKeywords =>
      'journal des modifications, changements, notes de version, nouveautés, historique';

  @override
  String get settingIssuesTitle => 'Tickets';

  @override
  String get settingIssuesDescription =>
      'Signaler un problème ou proposer une fonctionnalité sur GitHub.';

  @override
  String get settingIssuesKeywords =>
      'tickets, bogue, bug, problème, signaler, retour, demande de fonctionnalité, support';

  @override
  String get settingLicencesTitle => 'Licences';

  @override
  String get settingLicencesDescription =>
      'Rosebase est open source sous licence MIT et est construit avec des paquets open source, chacun sous sa propre licence.';

  @override
  String get settingLicencesKeywords =>
      'licence, open source, MIT, droit d\'auteur, mentions légales, tiers';

  @override
  String get showLicences => 'Afficher';

  @override
  String get openLinkButton => 'Ouvrir';

  @override
  String get settingReportProblemTitle => 'Signaler un problème';

  @override
  String get settingReportProblemDescription =>
      'Ouvre un rapport de bogue sur GitHub avec la version et le système renseignés. Le journal n\'y est ajouté que si vous l\'ajoutez après l\'avoir vu.';

  @override
  String get settingReportProblemKeywords =>
      'signaler, problème, bogue, bug, plantage, erreur, journal, retour, ticket';

  @override
  String get reportProblemButton => 'Signaler…';

  @override
  String get reportProblemIntro =>
      'Ouvre le formulaire de rapport de bogue sur GitHub avec ce qui figure ci-dessous. Le navigateur l\'envoie à GitHub à l\'ouverture de la page ; le rapport n\'est publié que lorsque vous l\'y envoyez, et les tickets sont publics.';

  @override
  String get reportVersionLabel => 'Version';

  @override
  String get reportSystemLabel => 'Système';

  @override
  String get reportAddLog => 'Ajouter le journal tel qu\'affiché';

  @override
  String reportLogFits(int shown, int total) {
    return 'Les $shown dernières des $total lignes du journal tiennent dans le rapport. Pour tout envoyer, joignez les fichiers du dossier du journal.';
  }

  @override
  String get openLogFolder => 'Ouvrir le dossier du journal';

  @override
  String get openOnGitHub => 'Ouvrir sur GitHub';

  @override
  String get logUnreadable => 'Le journal n\'a pas pu être lu.';

  @override
  String get logEmpty => 'Le journal est vide.';

  @override
  String get sshTunnel => 'Se connecter via un tunnel SSH';

  @override
  String get sshTunnelHint =>
      'L’hôte et le port ci-dessus sont ceux que voit le serveur SSH.';

  @override
  String get fieldSshHost => 'Hôte SSH';

  @override
  String get fieldSshPort => 'Port SSH';

  @override
  String get fieldSshUser => 'Utilisateur SSH';

  @override
  String get fieldSshAuth => 'Se connecter avec';

  @override
  String get sshAuthPassword => 'Mot de passe';

  @override
  String get sshAuthKey => 'Fichier de clé';

  @override
  String get sshAuthAgent => 'Agent SSH';

  @override
  String get fieldKeyFile => 'Fichier de clé';

  @override
  String get chooseKeyFile => 'Choisir un fichier de clé';

  @override
  String get fieldSshPassword => 'Mot de passe SSH';

  @override
  String get fieldPassphrase => 'Phrase secrète de la clé';

  @override
  String get hintNoPassphrase => 'aucune phrase secrète';

  @override
  String get sshAgentNote =>
      'Se connecte avec les clés de l’agent SSH en cours d’exécution.';

  @override
  String get secretsInKeyring =>
      'Les mots de passe et la phrase secrète de la clé sont conservés dans le trousseau du bureau.';

  @override
  String get sshVerifyFullUnsupported =>
      'verify-full ne peut pas vérifier le certificat à travers un tunnel SSH : choisissez require.';

  @override
  String trustedHostKey(String key) {
    return 'Clé d’hôte approuvée : $key';
  }

  @override
  String get forgetHostKey => 'Oublier';

  @override
  String hostKeyTitle(String server) {
    return 'Faire confiance au serveur SSH $server ?';
  }

  @override
  String get hostKeyWarning =>
      'Sa clé d’hôte n’est pas encore connue. Comparez l’empreinte ci-dessous avec celle que vous donne l’administrateur du serveur : si elles diffèrent, quelqu’un peut se trouver entre vous et le serveur.';

  @override
  String get hostKeyTrust => 'Faire confiance et se connecter';

  @override
  String connectionLostNotice(String reason) {
    return 'La connexion a été perdue ($reason). La prochaine requête se reconnecte ; ce que contenait sa session, comme une transaction ouverte ou le schéma choisi, est perdu.';
  }

  @override
  String lostBeforeCommit(String reason) {
    return 'La connexion a été perdue avant la validation des modifications ($reason) ; le serveur les a annulées : rien n’a été écrit. Les modifications sont toujours là ; Soumettre se reconnecte.';
  }

  @override
  String lostDuringCommit(String reason) {
    return 'La connexion a été perdue pendant la validation des modifications ($reason) : elles sont peut-être écrites, peut-être pas. Rechargez les lignes pour le voir avant de soumettre à nouveau, ce qui pourrait les écrire deux fois.';
  }

  @override
  String lostTransaction(String reason) {
    return 'La connexion a été perdue ($reason) et le serveur a annulé la transaction ouverte : les modifications soumises dans celle-ci ne sont pas dans la base. Les modifications encore affichées ne sont pas écrites non plus ; Soumettre se reconnecte et ouvre une nouvelle transaction.';
  }

  @override
  String get changesMayBeWritten => 'Les modifications sont peut-être écrites';

  @override
  String get transactionRolledBack => 'Transaction annulée';

  @override
  String structureLostUnchanged(String reason) {
    return 'La connexion a été perdue avant la validation des modifications ($reason) : la table est inchangée. Exécuter se reconnecte.';
  }

  @override
  String structureLostCommit(String reason) {
    return 'La connexion a été perdue pendant la validation des modifications ($reason) : elles sont peut-être appliquées, peut-être pas. La table a été relue ; comparez-la avec ce que vous vouliez.';
  }

  @override
  String structureLostPartly(int applied, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      applied,
      locale: localeName,
      other: 'après que $applied instructions ont pris effet',
      one: 'après qu’1 instruction a pris effet',
      zero: 'avant qu’aucune instruction ne prenne effet',
    );
    return 'La connexion a été perdue ($reason) $_temp0 ; la table a été relue. Cette instruction a peut-être été appliquée, peut-être pas :';
  }

  @override
  String get structureNotRun => 'Celles-ci n’ont pas été exécutées :';

  @override
  String structureAppliedBefore(String driver) {
    return '$driver valide chaque instruction : celles d’avant ont pris effet, et la table a été relue.';
  }

  @override
  String get readOnlySource => 'Lecture seule';

  @override
  String get readOnlySourceHint =>
      'La base refuse les modifications, pour que rien ne soit changé par accident. Une console peut le désactiver en SQL ; seuls les droits de l’utilisateur l’en empêchent.';

  @override
  String get readOnlySourceTooltip =>
      'Lecture seule : la base refuse les modifications';

  @override
  String get readOnlyDetail => 'lecture seule';

  @override
  String get readOnlySourceBlocked =>
      'La source de données est en lecture seule : ses lignes ne peuvent pas être modifiées ni importées ici.';

  @override
  String get readOnlyStructure =>
      'La source de données est en lecture seule : les modifications peuvent être préparées et ouvertes dans une console, mais pas exécutées ici.';

  @override
  String get actionMakeReadOnly => 'Passer en lecture seule';

  @override
  String get actionAllowChanges => 'Autoriser les modifications';

  @override
  String get actionColour => 'Couleur';

  @override
  String get colourNone => 'Aucune';

  @override
  String get colourRed => 'Rouge';

  @override
  String get colourOrange => 'Orange';

  @override
  String get colourYellow => 'Jaune';

  @override
  String get colourGreen => 'Vert';

  @override
  String get colourTeal => 'Bleu canard';

  @override
  String get colourBlue => 'Bleu';

  @override
  String get colourPurple => 'Violet';

  @override
  String get colourPink => 'Rose';

  @override
  String get colourGrey => 'Gris';

  @override
  String dropSchemaTitle(String name) {
    return 'Supprimer le schéma $name ?';
  }

  @override
  String dropDatabaseTitle(String name) {
    return 'Supprimer la base de données $name ?';
  }

  @override
  String get dropSchemaWarning =>
      'Le schéma est supprimé sur le serveur et les onglets de ses tables sont fermés. Cette action est irréversible.';

  @override
  String get dropDatabaseWarning =>
      'La base de données est supprimée sur le serveur avec toutes ses tables et leurs lignes, et leurs onglets sont fermés. Cette action est irréversible.';

  @override
  String dropDefaultDatabaseWarning(String name) {
    return '$name est la base par défaut de la source de données, qui n’en aura plus.';
  }

  @override
  String get dropSchemaCascade =>
      'CASCADE : supprimer aussi tout son contenu et ce qui en dépend. Sans cela, seul un schéma vide peut être supprimé';

  @override
  String dropTablesTitle(int count) {
    return 'Supprimer les tables sélectionnées ($count) ?';
  }

  @override
  String dropViewsTitle(int count) {
    return 'Supprimer les vues sélectionnées ($count) ?';
  }

  @override
  String dropTablesAndViewsTitle(int count) {
    return 'Supprimer les tables et vues sélectionnées ($count) ?';
  }

  @override
  String dropSchemasTitle(int count) {
    return 'Supprimer les schémas sélectionnés ($count) ?';
  }

  @override
  String dropDatabasesTitle(int count) {
    return 'Supprimer les bases de données sélectionnées ($count) ?';
  }

  @override
  String truncateTablesTitle(int count) {
    return 'Supprimer toutes les lignes des tables sélectionnées ($count) ?';
  }

  @override
  String removeSourcesTitle(int count) {
    return 'Retirer les sources de données sélectionnées ($count) ?';
  }

  @override
  String get dropSeveralWarning =>
      'Tout est supprimé avec son contenu et les onglets correspondants sont fermés. Cette action est irréversible.';

  @override
  String get truncateSeveralWarning =>
      'Les tables sont conservées, toutes leurs lignes sont supprimées. Cette action est irréversible.';

  @override
  String get removeSourcesWarning =>
      'Les sources de données sont retirées de la liste avec leurs paramètres de connexion et leurs mots de passe enregistrés. Les bases de données elles-mêmes ne sont pas modifiées.';

  @override
  String changePartlyMade(int done, int total) {
    return 'Terminé : $done sur $total. Les instructions restantes sont affichées ici.';
  }

  @override
  String tableNotWritable(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'calculatedColumns':
          'Cette table a des colonnes calculées, qui ne sont pas écrites ici.',
      'columnType':
          'Cette table a une colonne d\'un type qui n\'est pas écrit ici.',
      'oldFormat': 'Les fichiers Access 97 ne sont pas modifiés ici.',
      'openInAccess':
          'Access a ce fichier ouvert ; fermez-le là-bas pour le modifier ici.',
      'linkedTable': 'Cette table est liée depuis un autre fichier, qui est lu ici mais pas modifié.',
      'other': 'Les fichiers Access 97 ne sont pas modifiés ici.',
    });
    return '$_temp0';
  }

  @override
  String structureNotAltered(String driver) {
    return 'Les définitions de tables des fichiers $driver ne sont pas modifiées ici : les changements peuvent être préparés et ouverts dans une console.';
  }

  @override
  String get treeForms => 'Formulaires';

  @override
  String get formFirstRecord => 'Premier enregistrement';

  @override
  String get formPreviousRecord => 'Enregistrement précédent';

  @override
  String get formNextRecord => 'Enregistrement suivant';

  @override
  String get formLastRecord => 'Dernier enregistrement';

  @override
  String formRecordOf(int current, int count) {
    return 'Enregistrement $current sur $count';
  }

  @override
  String formReadOnly(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'form': 'Le formulaire lui-même n\'autorise pas les modifications.',
      'source': 'Les enregistrements du formulaire ne sont pas les lignes d\'une table de ce fichier : ils sont seulement affichés.',
      'noKey': 'La clé primaire de la table du formulaire n\'est pas parmi ses champs : ses lignes ne peuvent pas être retrouvées pour les modifier.',
      'other': 'La table du formulaire ne peut pas être modifiée ici, ou la source de données est en lecture seule.',
    });
    return '$_temp0';
  }

  @override
  String formVbaNotRun(String handler) {
    return 'Ceci exécute du code VBA ($handler), qui n\'est pas exécuté ici.';
  }

  @override
  String formActionNotRun(String action) {
    return 'L\'action de macro $action n\'est pas exécutée ici.';
  }

  @override
  String formMacroFailed(String message) {
    return 'La macro n\'a pas pu s\'exécuter : $message';
  }

  @override
  String get formNewRecord => 'Nouvel enregistrement';

  @override
  String get formNewRecordShown => 'Nouvel enregistrement';

  @override
  String get formSaveRecord => 'Enregistrer';

  @override
  String get formCancelRecord => 'Abandonner le nouvel enregistrement';

  @override
  String get formDeleteRecord => 'Supprimer l\'enregistrement';

  @override
  String formDeleteRecordTitle(String table) {
    return 'Supprimer cet enregistrement de $table ?';
  }

  @override
  String get formDeleteRecordWarning =>
      'La ligne est supprimée du fichier immédiatement et ne peut pas être restaurée.';

  @override
  String get treeModules => 'Modules';

  @override
  String get vbaShownNotRun => 'Le code VBA est affiché ici, pas exécuté.';

  @override
  String vbaModuleMissing(String module) {
    return 'Le fichier n\'a pas de module VBA nommé $module.';
  }

  @override
  String vbaProcedureMissing(String procedure) {
    return 'Le VBA du fichier n\'a pas de procédure $procedure.';
  }

  @override
  String get vbaOpenModule => 'Ouvrir le module';

  @override
  String vbaCodeTitle(String procedure) {
    return 'VBA : $procedure';
  }

  @override
  String get treeReports => 'États';

  @override
  String get reportRefresh => 'Remettre en page';

  @override
  String get reportZoomOut => 'Zoom arrière';

  @override
  String get reportZoomIn => 'Zoom avant';

  @override
  String get reportFitWidth => 'Ajuster à la largeur';

  @override
  String reportPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String reportErrors(int count, String reasons) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count expressions n\'ont pas pu être calculées ; leurs contrôles affichent #Error :',
      one: 'Une expression n\'a pas pu être calculée ; ses contrôles affichent #Error :',
    );
    return '$_temp0\n$reasons';
  }

  @override
  String reportPageLabel(int number) {
    return 'Page $number';
  }

  @override
  String get macroChangeTitle =>
      'Exécuter une instruction qui modifie des lignes ?';

  @override
  String get macroChangeWarning =>
      'La macro du formulaire l\'exécute aussitôt sur le fichier ; les lignes modifiées ne peuvent pas être restaurées.';

  @override
  String get macroChangeRun => 'Exécuter';

  @override
  String passwordTitle(String name) {
    return 'Mot de passe de $name';
  }

  @override
  String get passwordWrong => 'Ce mot de passe n\'ouvre pas le fichier.';

  @override
  String get passwordRemember => 'Mémoriser dans le trousseau du bureau';

  @override
  String get passwordOpen => 'Ouvrir';

  @override
  String get cellMenuAttachFile => 'Joindre un fichier…';

  @override
  String get cellMenuSaveAttachments => 'Enregistrer les pièces jointes…';

  @override
  String attachmentsSaved(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers enregistrés dans $folder',
      one: '1 fichier enregistré dans $folder',
    );
    return '$_temp0';
  }

  @override
  String get fontBuiltIn => 'intégrée';

  @override
  String get fontDesktop => 'police du bureau';

  @override
  String get commandFieldHint => 'Aller à une table, un onglet, un réglage…';

  @override
  String get statusCommands => 'Commandes';

  @override
  String get statusTransactionOpen => 'Transaction ouverte';

  @override
  String get explorerTitle => 'Sources de données';

  @override
  String get readOnlyTag => 'RO';

  @override
  String get sshTag => 'SSH';

  @override
  String get sshTagTooltip => 'Se connecte par un tunnel SSH';

  @override
  String get sourceConnected => 'Connectée';

  @override
  String get sourceNotConnected => 'Non connectée';

  @override
  String sourcesActive(int count) {
    return '$count actives';
  }

  @override
  String pendingChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modifications non enregistrées',
      one: '1 modification non enregistrée',
    );
    return '$_temp0';
  }

  @override
  String pendingCells(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cellules',
      one: '1 cellule',
    );
    return '$_temp0';
  }

  @override
  String pendingAddedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouvelles lignes',
      one: '1 nouvelle ligne',
    );
    return '$_temp0';
  }

  @override
  String pendingDeletedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes supprimées',
      one: '1 ligne supprimée',
    );
    return '$_temp0';
  }

  @override
  String get showSqlButton => 'Voir le SQL';

  @override
  String get revertButton => 'Annuler';

  @override
  String get pendingTabTooltip => 'Modifications pas encore envoyées';

  @override
  String get settingsAppearanceDescription =>
      'Thème, couleurs, polices et taille de l’interface. Les changements s’appliquent aussitôt.';

  @override
  String get settingsTabsDescription => 'Où se placent les onglets.';

  @override
  String get settingsDataViewsDescription =>
      'Comment la grille affiche les lignes.';

  @override
  String get settingsEditorDescription => 'Police de l’éditeur SQL.';

  @override
  String get settingsKeymapDescription =>
      'Les touches de chaque commande. Une commande peut en avoir plusieurs ; appuyez sur une dans la recherche pour trouver sa commande.';

  @override
  String get settingsBackupDescription =>
      'Vos réglages dans un fichier à part, à garder ou à emporter sur un autre ordinateur.';

  @override
  String get settingsPrivacyDescription =>
      'Ce que l’application garde sur votre ordinateur et ce qu’elle envoie.';

  @override
  String get settingsAboutDescription =>
      'La version, ses mises à jour et où signaler un problème.';

  @override
  String get settingChanged => 'modifié';

  @override
  String get settingResetTooltip => 'Revenir à la valeur par défaut';

  @override
  String get settingsChangedNote =>
      'Les réglages modifiés sont marqués ; chaque marque rétablit la valeur par défaut.';

  @override
  String get settingsResetAll => 'Tout réinitialiser';

  @override
  String settingsResetAllTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Réinitialiser $count réglages ?',
      one: 'Réinitialiser 1 réglage ?',
    );
    return '$_temp0';
  }

  @override
  String get settingsResetAllWarning => 'Les valeurs choisies sont perdues.';

  @override
  String columnCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colonnes',
      one: '1 colonne',
    );
    return '$_temp0';
  }

  @override
  String get primaryKeyTooltip => 'Clé primaire';

  @override
  String get foreignKeyTooltip => 'Clé étrangère';

  @override
  String get noRelations =>
      'Aucune table ne fait référence à celle-ci, et elle ne fait référence à aucune.';

  @override
  String get referencesTitle => 'Fait référence à';

  @override
  String get referencedByTitle => 'Référencée par';

  @override
  String get structureTitle => 'Structure';

  @override
  String get relationsTitle => 'Relations';

  @override
  String get searchKeySelect => 'choisir';

  @override
  String get searchKeyOpen => 'ouvrir';

  @override
  String get searchKeyNextCategory => 'catégorie suivante';

  @override
  String get actionPinTable => 'Épingler en haut';

  @override
  String get actionUnpinTable => 'Désépingler';

  @override
  String get settingConfirmSubmitTitle => 'Confirmer avant d’envoyer';

  @override
  String get settingConfirmSubmitDescription =>
      'Montre les instructions qui écrivent les modifications d’une table avant de les exécuter.';

  @override
  String get settingConfirmSubmitKeywords =>
      'enregistrer,commit,sql,aperçu,confirmer';

  @override
  String confirmSubmitTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Exécuter $count instructions ?',
      one: 'Exécuter 1 instruction ?',
    );
    return '$_temp0';
  }

  @override
  String get confirmSubmitWarning =>
      'Elles écrivent les modifications dans la base.';

  @override
  String get menuFile => 'Fichier';

  @override
  String get menuEdit => 'Édition';

  @override
  String get menuView => 'Affichage';

  @override
  String get menuQuery => 'Requête';

  @override
  String get menuWindow => 'Fenêtre';

  @override
  String get settingsCategoryExplorer => 'Arbre de la base';

  @override
  String get settingsExplorerDescription =>
      'Comment l’arbre à gauche montre les sources de données et leur contenu.';

  @override
  String get settingGroupTablesTitle => 'Grouper les tables par préfixe';

  @override
  String get settingGroupTablesDescription =>
      'Un dossier de 30 tables ou plus regroupe celles dont le nom commence pareil, comme members_….';

  @override
  String get settingGroupTablesKeywords =>
      'préfixe,groupe,dossier,arbre,tables';

  @override
  String get settingGroupTabsTitle => 'Grouper les onglets par source';

  @override
  String get settingGroupTabsDescription =>
      'Les onglets de chaque source dans la colonne portent son nom au-dessus.';

  @override
  String get settingGroupTabsKeywords =>
      'groupe,source,connexion,onglets,colonne,titre';

  @override
  String get settingGroupTabsOnlyInColumn =>
      'Seulement pour les onglets en colonne à droite : placez les onglets à droite.';

  @override
  String get settingWindowButtonsTitle => 'Boutons de la fenêtre';

  @override
  String get settingWindowButtonsDescription =>
      'Les boutons de la barre de titre. Avec un gestionnaire de fenêtres en mosaïque, les fenêtres sont rarement réduites ou agrandies, et Fermer peut suffire.';

  @override
  String get settingWindowButtonsKeywords =>
      'barre de titre, réduire, agrandir, fermer, masquer, mosaïque, gestionnaire de fenêtres, niri, sway, hyprland';

  @override
  String get settingWindowButtonsDesktopBar =>
      'Le bureau dessine la barre de titre de cette fenêtre et ses boutons.';
}
