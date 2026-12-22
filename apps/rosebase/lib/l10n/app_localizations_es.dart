// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get settingsCategoryAppearance => 'Apariencia';

  @override
  String get settingsCategoryTabs => 'Pestañas';

  @override
  String get settingsCategoryDataViews => 'Vistas de datos';

  @override
  String get settingsCategoryEditor => 'Editor SQL';

  @override
  String get systemDefault => 'Predeterminado del sistema';

  @override
  String get settingLanguageTitle => 'Idioma';

  @override
  String get settingLanguageDescription =>
      'El idioma de la interfaz. Predeterminado del sistema sigue el idioma del escritorio.';

  @override
  String get settingLanguageKeywords =>
      'idioma, lengua, traducción, localización, configuración regional';

  @override
  String get settingThemeTitle => 'Tema';

  @override
  String get settingThemeDescription =>
      'Colores claros u oscuros, o los que use el sistema.';

  @override
  String get settingThemeKeywords =>
      'color, modo oscuro, noche, esquema de colores, apariencia';

  @override
  String get themeModeSystem => 'Sistema';

  @override
  String get themeModeLight => 'Claro';

  @override
  String get themeModeDark => 'Oscuro';

  @override
  String get settingLightSchemeTitle => 'Esquema de colores claro';

  @override
  String get settingLightSchemeDescription =>
      'Colores de la interfaz, la cuadrícula de datos y el editor SQL en el tema claro.';

  @override
  String get settingDarkSchemeTitle => 'Esquema de colores oscuro';

  @override
  String get settingDarkSchemeDescription =>
      'Colores de la interfaz, la cuadrícula de datos y el editor SQL en el tema oscuro.';

  @override
  String get settingSchemeKeywords =>
      'color, paleta, sintaxis, resaltado, resaltado de sintaxis';

  @override
  String get settingHighContrastTitle => 'Alto contraste';

  @override
  String get settingHighContrastDescription =>
      'Aumenta el contraste del texto, las líneas y los colores de sintaxis en cualquier esquema de colores.';

  @override
  String get settingHighContrastKeywords =>
      'contraste, accesibilidad, a11y, legibilidad, color';

  @override
  String get settingInterfaceFontTitle => 'Fuente de la interfaz';

  @override
  String get settingInterfaceFontDescription =>
      'Paneles, pestañas, menús y diálogos. Por defecto Inter, que viene con la aplicación.';

  @override
  String get settingFontKeywords =>
      'fuente, tipografía, tipo de letra, familia, texto';

  @override
  String get settingInterfaceFontSizeTitle => 'Tamaño de fuente de la interfaz';

  @override
  String settingInterfaceFontSizeDescription(int min, int max) {
    return 'Paneles, pestañas, menús y diálogos, de $min a $max; las tablas y el editor SQL tienen el suyo.';
  }

  @override
  String get settingFontSizeKeywords =>
      'texto, fuente, puntos, tamaño, más grande, más pequeño';

  @override
  String get settingInterfaceScaleTitle => 'Escala de la interfaz';

  @override
  String get settingInterfaceScaleDescription =>
      'El tamaño de toda la interfaz.';

  @override
  String settingInterfaceScaleDescriptionWithKeys(
    String zoomIn,
    String zoomOut,
    String reset,
  ) {
    return 'El tamaño de toda la interfaz. $zoomIn y $zoomOut hacen zoom, $reset lo restablece.';
  }

  @override
  String get settingInterfaceScaleKeywords =>
      'zoom, ampliar, aumentar, escala, dpi, más grande, más pequeño';

  @override
  String get settingTabPlacementTitle => 'Posición de las pestañas';

  @override
  String get settingTabPlacementDescription =>
      'Una fila de pestañas sobre la pestaña abierta, o una columna redimensionable a la derecha.';

  @override
  String get settingTabPlacementKeywords =>
      'posición, ubicación, diseño, lado, vertical, horizontal';

  @override
  String get tabPlacementTop => 'Arriba';

  @override
  String get tabPlacementRight => 'Derecha';

  @override
  String get settingGridFontTitle => 'Fuente';

  @override
  String get settingGridFontDescription =>
      'Texto de la cuadrícula de datos. Por defecto JetBrains Mono, que viene con la aplicación.';

  @override
  String get settingGridFontKeywords => 'cuadrícula, tabla, rejilla, datos';

  @override
  String get settingGridFontSizeTitle => 'Tamaño de fuente';

  @override
  String settingGridFontSizeDescription(int min, int max) {
    return 'Texto de la cuadrícula de datos, de $min a $max; el editor SQL usa un punto más.';
  }

  @override
  String get settingRowHeightTitle => 'Altura de fila';

  @override
  String get settingRowHeightDescription =>
      'La altura de una fila de la cuadrícula de datos, en píxeles lógicos; nunca menor de lo que necesita el tamaño de fuente.';

  @override
  String get settingRowHeightKeywords =>
      'fila, línea, espaciado, interlineado, densidad, compacto';

  @override
  String get settingPageSizeTitle => 'Tamaño de página';

  @override
  String get settingPageSizeDescription =>
      'Filas que una consulta obtiene antes de pausarse; una pestaña de tabla puede elegir el suyo.';

  @override
  String get settingPageSizeKeywords =>
      'límite, obtener, paginación, páginas, resultados';

  @override
  String get pageSizeAll => 'Todas';

  @override
  String get settingEditorFontTitle => 'Fuente';

  @override
  String get settingEditorFontDescription =>
      'El editor SQL y el SQL en otros lugares: filtros, DDL, valores. Por defecto JetBrains Mono, que viene con la aplicación.';

  @override
  String get settingEditorFontKeywords =>
      'consola, código, monoespaciada, ancho fijo, editor';

  @override
  String get settingSoftWrapTitle => 'Ajustar las líneas largas';

  @override
  String get settingSoftWrapDescription =>
      'Una línea demasiado larga para el editor SQL continúa debajo; desactivado, el editor se desplaza en horizontal y su barra de desplazamiento sigue exacta en scripts largos.';

  @override
  String get settingSoftWrapKeywords =>
      'ajuste, ajuste de línea, líneas largas';

  @override
  String get settingInlineHintsTitle => 'Mostrar nombres en las sentencias';

  @override
  String get settingInlineHintsDescription =>
      'Muestra en el editor SQL, antes de un valor, la columna a la que va, y antes de un literal, el parámetro para el que se pasa.';

  @override
  String get settingInlineHintsKeywords =>
      'sugerencias, pistas, nombres de parámetros, nombres de columnas, insert';

  @override
  String settingsNoMatch(String query) {
    return 'Ningún ajuste coincide con «$query»';
  }

  @override
  String get settingsSearchHint => 'Buscar ajustes';

  @override
  String get clearSearchTooltip => 'Borrar (Esc)';

  @override
  String get fontSearchHint => 'Buscar fuentes';

  @override
  String get fontListFailed => 'No se pudieron listar las fuentes instaladas.';

  @override
  String get fontNoMatch => 'Ninguna fuente coincide.';

  @override
  String get tabSearchHint => 'Buscar pestañas';

  @override
  String get noTabsHint =>
      'Haga doble clic en un origen de datos para abrir una consola, o en una tabla para ver sus datos';

  @override
  String get settingsButtonTooltip => 'Ajustes';

  @override
  String get hideSettingsCategoriesTooltip => 'Ocultar las categorías';

  @override
  String get showSettingsCategoriesTooltip => 'Mostrar las categorías';

  @override
  String get allTabsTooltip => 'Todas las pestañas';

  @override
  String get noMatchingTabs => 'Ninguna pestaña coincide';

  @override
  String get closeTabTooltip => 'Cerrar';

  @override
  String get fileTypeAll => 'Todos los archivos';

  @override
  String get fileTypeSqlite => 'Bases de datos SQLite';

  @override
  String get fileTypeAccess => 'Bases de datos de Microsoft Access';

  @override
  String get flatpakFolderNotAllowed =>
      'SQLite necesita la carpeta de este archivo y Flatpak no permite que Rosebase la abra. Permita la carpeta en una terminal y vuelva a iniciar Rosebase: flatpak override --user --filesystem=<carpeta> dev.rosebase.rosebase';

  @override
  String get cancel => 'Cancelar';

  @override
  String get close => 'Cerrar';

  @override
  String get copy => 'Copiar';

  @override
  String get editorCut => 'Cortar';

  @override
  String get editorPaste => 'Pegar';

  @override
  String get editorUndo => 'Deshacer';

  @override
  String get editorRedo => 'Rehacer';

  @override
  String get save => 'Guardar';

  @override
  String get search => 'Buscar';

  @override
  String get renameDataSourceTitle => 'Renombrar origen de datos';

  @override
  String get rename => 'Renombrar';

  @override
  String get addDataSourceTooltip => 'Añadir un origen de datos';

  @override
  String addServerSource(String driver) {
    return '$driver…';
  }

  @override
  String addFileSource(String driver) {
    return 'Archivo $driver…';
  }

  @override
  String get openSqliteFile => 'Abrir un archivo de base de datos…';

  @override
  String get treeSearchHint => 'Buscar en la base de datos';

  @override
  String get treeNoTables => 'Sin tablas';

  @override
  String get treeTables => 'tablas';

  @override
  String get treeViews => 'vistas';

  @override
  String get treeRoutines => 'rutinas';

  @override
  String get treeIndexes => 'índices';

  @override
  String get treeNotNull => 'not null';

  @override
  String get treeUniqueIndex => 'único';

  @override
  String get loading => 'Cargando…';

  @override
  String get chooseSchemasTooltip => 'Elegir los esquemas que se muestran';

  @override
  String get chooseDatabasesTooltip =>
      'Elegir las bases de datos que se muestran';

  @override
  String shownOfAll(int shown, int all) {
    return '$shown de $all';
  }

  @override
  String get actionOpenConsole => 'Abrir consola';

  @override
  String get actionRefresh => 'Actualizar';

  @override
  String get actionEdit => 'Editar…';

  @override
  String get actionRename => 'Renombrar…';

  @override
  String get actionRemove => 'Quitar';

  @override
  String get actionOpenData => 'Abrir datos';

  @override
  String get shownSchemas => 'Esquemas mostrados';

  @override
  String get allSchemas => 'Todos los esquemas';

  @override
  String get shownDatabases => 'Bases de datos mostradas';

  @override
  String get allDatabases => 'Todas las bases de datos';

  @override
  String fillIn(String fields) {
    return 'Rellene: $fields';
  }

  @override
  String connectedTo(String driver, String version) {
    return 'Conectado · $driver $version';
  }

  @override
  String keyringSaveFailed(String error) {
    return 'No se pudo guardar la contraseña en el llavero: $error';
  }

  @override
  String editSourceTitle(String driver) {
    return 'Editar origen $driver';
  }

  @override
  String newSourceTitle(String driver) {
    return 'Nuevo origen $driver';
  }

  @override
  String get fieldName => 'Nombre';

  @override
  String get fieldHost => 'Host';

  @override
  String get fieldPort => 'Puerto';

  @override
  String get fieldDatabase => 'Base de datos';

  @override
  String get fieldUser => 'Usuario';

  @override
  String get fieldPassword => 'Contraseña';

  @override
  String get fieldDefaultSchema => 'Esquema predeterminado';

  @override
  String get fieldTls => 'TLS';

  @override
  String get noDatabaseHint =>
      'ninguna: nombrar las tablas con su base de datos';

  @override
  String get passwordUnchangedHint => 'sin cambios';

  @override
  String get passwordInKeyring =>
      'La contraseña se guarda en el llavero del escritorio.';

  @override
  String get testConnection => 'Probar conexión';

  @override
  String copiedTruncated(String size, int rows) {
    return 'Se copiaron las primeras $size celdas de $rows filas: la selección supera el límite de copia';
  }

  @override
  String copiedCells(String size) {
    return 'Se copiaron $size celdas';
  }

  @override
  String get connecting => 'Conectando…';

  @override
  String cannotOpen(String name, String error) {
    return 'No se puede abrir $name: $error';
  }

  @override
  String get running => 'Ejecutando…';

  @override
  String get noResultSet =>
      'La consulta no devolvió ningún conjunto de resultados';

  @override
  String runQueryHint(String shortcut) {
    return 'Ejecute una consulta con $shortcut';
  }

  @override
  String get noRows => 'Sin filas';

  @override
  String get noRowsMatchFilter => 'Ninguna fila coincide con el filtro';

  @override
  String rowCount(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'filas',
      one: 'fila',
    );
    return '$rows $_temp0';
  }

  @override
  String rowsAffected(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'filas afectadas',
      one: 'fila afectada',
    );
    return '$rows $_temp0';
  }

  @override
  String milliseconds(int ms) {
    return '$ms ms';
  }

  @override
  String get valuePanelTooltip => 'Panel de valor (Shift+Enter)';

  @override
  String get viewOptionsTooltip => 'Opciones de vista';

  @override
  String get viewTranspose => 'Transponer';

  @override
  String errorPosition(int line, int column) {
    return 'línea $line, columna $column';
  }

  @override
  String get error => 'Error';

  @override
  String errorAt(String position) {
    return 'Error en $position';
  }

  @override
  String cannotCount(String error) {
    return 'No se puede contar: $error';
  }

  @override
  String get fileTypeDelimited => 'Archivos CSV y TSV';

  @override
  String cannotRead(String path, String reason) {
    return 'No se puede leer $path: $reason';
  }

  @override
  String get csvUnclosedQuote => 'un campo entre comillas no está cerrado';

  @override
  String get csvQuoteInUnquotedField =>
      'una comilla dentro de un campo sin comillas';

  @override
  String get csvTextAfterQuotedField =>
      'texto después de un campo entre comillas';

  @override
  String fileIsEmpty(String path) {
    return '$path está vacío';
  }

  @override
  String noSuchColumns(String table, String columns) {
    return 'No existen estas columnas en $table: $columns';
  }

  @override
  String importFieldCountMismatch(int row, int fields, int header) {
    return 'La fila $row tiene $fields campos, el encabezado $header';
  }

  @override
  String importedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se añadieron $count filas',
      one: 'Se añadió 1 fila',
    );
    return '$_temp0: envíelas para escribirlas en la tabla';
  }

  @override
  String get submitBeforeSorting =>
      'Envíe o revierta los cambios para ordenar las filas';

  @override
  String get zeroRows => '0 filas';

  @override
  String get ofCounting => 'de …';

  @override
  String ofTotal(String total) {
    return 'de $total';
  }

  @override
  String ofAtLeast(String total) {
    return 'de $total+';
  }

  @override
  String get changesNotWritten => 'Los cambios no se escribieron';

  @override
  String intervalMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String intervalSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get firstPage => 'Primera página';

  @override
  String get previousPage => 'Página anterior';

  @override
  String get nextPage => 'Página siguiente';

  @override
  String get lastPage => 'Última página';

  @override
  String get pageSize => 'Tamaño de página';

  @override
  String get countRows => 'Contar filas';

  @override
  String get reloadTooltip => 'Recargar';

  @override
  String get autoRefresh => 'Actualización automática';

  @override
  String autoRefreshEvery(String interval) {
    return 'Actualización automática cada $interval';
  }

  @override
  String get autoRefreshOff => 'Desactivada';

  @override
  String everyInterval(String interval) {
    return 'Cada $interval';
  }

  @override
  String get stopTooltip => 'Detener';

  @override
  String get addRowTooltip => 'Añadir fila';

  @override
  String get deleteRowsTooltip =>
      'Eliminar o restaurar las filas seleccionadas';

  @override
  String get revertTooltip => 'Revertir los cambios';

  @override
  String get previewChangesTooltip => 'Vista previa de los cambios';

  @override
  String get tablePanelChanges => 'Cambios';

  @override
  String queryConsoleTitle(String table) {
    return '$table: consola';
  }

  @override
  String get toConsole => 'A la consola';

  @override
  String get toConsoleTooltip =>
      'Añade la consulta al final de la consola de la tabla';

  @override
  String get submitTooltip => 'Enviar';

  @override
  String get transactionAuto => 'Tx: Auto';

  @override
  String get transactionManual => 'Tx: Manual';

  @override
  String get commit => 'Commit';

  @override
  String get rollback => 'Rollback';

  @override
  String get importTooltip => 'Importar filas desde un archivo CSV o TSV';

  @override
  String get blockedDefinitionLoading => 'Leyendo la definición de la tabla…';

  @override
  String blockedDefinitionUnreadable(String error) {
    return 'No se puede leer la definición de la tabla: $error';
  }

  @override
  String get blockedNoPrimaryKey =>
      'La tabla no tiene clave primaria ni columnas para encontrar una fila, así que la edición está desactivada.';

  @override
  String get rowsFoundByValues =>
      'La tabla no tiene clave primaria: una fila se busca por todos sus valores. Un cambio que afecta a varias filas idénticas se rechaza.';

  @override
  String blockedKeyColumnsMissing(String columns) {
    return 'Al resultado le falta la columna clave $columns.';
  }

  @override
  String rowCountMismatch(String statement, int changed) {
    return '$statement\nmodificó $changed filas en lugar de una, así que no se escribió nada. Puede que la fila haya cambiado desde que se leyó: recargue e inténtelo de nuevo.';
  }

  @override
  String get refusedNotConnected => 'Sin conexión';

  @override
  String get refusedQueryRunning => 'Hay una consulta en ejecución';

  @override
  String get runStatementTooltip => 'Ejecutar la sentencia en el cursor';

  @override
  String get runAllTooltip => 'Ejecutar todas las sentencias';

  @override
  String get historyTooltip => 'Historial de consultas';

  @override
  String get historyEmpty =>
      'Aún no se han ejecutado consultas en este origen de datos';

  @override
  String get historyEmptyTab =>
      'Aún no se han ejecutado consultas en esta pestaña';

  @override
  String get nothingMatches => 'Sin coincidencias';

  @override
  String get insert => 'Insertar';

  @override
  String get valueTitle => 'Valor';

  @override
  String get recordTitle => 'Registro';

  @override
  String get openInValueTab => 'Abrir en la pestaña Valor';

  @override
  String get selectCell => 'Seleccione una celda';

  @override
  String valueSubtitle(String type, int row) {
    return '$type · fila $row';
  }

  @override
  String characterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count caracteres',
      one: '1 carácter',
    );
    return '$_temp0';
  }

  @override
  String showingFirst(int count) {
    return 'se muestran los primeros $count';
  }

  @override
  String get formatJson => 'Formatear JSON';

  @override
  String get rawValue => 'Sin formato';

  @override
  String cannotSave(String reason) {
    return 'No se puede guardar: $reason';
  }

  @override
  String overwriteTitle(String name) {
    return '¿Reemplazar $name?';
  }

  @override
  String get overwriteWarning =>
      'El archivo ya existe. Se perderá su contenido.';

  @override
  String get actionReplace => 'Reemplazar';

  @override
  String savedRows(int count, String path) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se guardaron $count filas',
      one: 'Se guardó 1 fila',
    );
    return '$_temp0 en $path';
  }

  @override
  String get export => 'Exportar';

  @override
  String get exportSqlInserts => 'Sentencias SQL INSERT';

  @override
  String get pickerToggleTooltip => 'Mostrar u ocultar el selector (Alt+Down)';

  @override
  String get pickerNow => 'Ahora';

  @override
  String get pickerToday => 'Hoy';

  @override
  String get pickerCloseTooltip =>
      'Cerrar el selector y escribir el valor (Esc)';

  @override
  String get previousMonth => 'Mes anterior';

  @override
  String get nextMonth => 'Mes siguiente';

  @override
  String get previousYear => 'Año anterior';

  @override
  String get nextYear => 'Año siguiente';

  @override
  String get earlierYears => 'Años anteriores';

  @override
  String get laterYears => 'Años posteriores';

  @override
  String get chooseMonth => 'Elegir un mes';

  @override
  String get chooseYear => 'Elegir un año';

  @override
  String get settingsTabTitle => 'Ajustes';

  @override
  String get keyringDismissed => 'se cerró la solicitud del llavero';

  @override
  String get defaultSchemaTag => 'predeterminado';

  @override
  String get monospaceTag => 'mono';

  @override
  String get settingsCategoryKeymap => 'Atajos de teclado';

  @override
  String get keymapKeywords =>
      'atajo, atajo de teclado, tecla rápida, combinación de teclas, teclado';

  @override
  String actionWithShortcut(String action, String shortcut) {
    return '$action ($shortcut)';
  }

  @override
  String get runQueryHintNoShortcut => 'Ejecute una consulta con el botón ▶';

  @override
  String get noShortcut => 'Sin atajo';

  @override
  String get addShortcutTooltip => 'Añadir un atajo';

  @override
  String removeShortcutTooltip(String shortcut) {
    return 'Quitar $shortcut';
  }

  @override
  String get resetShortcutsTooltip => 'Restaurar los atajos predeterminados';

  @override
  String get pressShortcut => 'Pulse un atajo…';

  @override
  String shortcutNeedsModifier(
    String shortcut,
    String control,
    String alt,
    String meta,
  ) {
    return '$shortcut necesita $control, $alt o $meta';
  }

  @override
  String shortcutTaken(String shortcut, String command) {
    return '$shortcut ya está asignado a «$command».';
  }

  @override
  String get reassignShortcut => 'Reasignar';

  @override
  String get findByShortcutTooltip => 'Buscar una acción por su atajo';

  @override
  String shortcutNotBound(String shortcut) {
    return 'Ninguna acción usa $shortcut';
  }

  @override
  String get commandOpenFileTitle => 'Abrir archivo';

  @override
  String get commandOpenFileDescription =>
      'Pide un archivo de base de datos para añadirlo como origen de datos, o un archivo SQL para editarlo en una consola.';

  @override
  String get commandGlobalSearchTitle => 'Buscar en todo';

  @override
  String get commandGlobalSearchDescription =>
      'Encuentra orígenes de datos, las tablas y columnas ya leídas, las pestañas abiertas y los ajustes.';

  @override
  String get commandNewConsoleTitle => 'Nueva consola';

  @override
  String get commandNewConsoleDescription =>
      'Abre una consola en la fuente de datos de la pestaña actual.';

  @override
  String get commandSaveFileTitle => 'Guardar';

  @override
  String get commandSaveFileDescription =>
      'Guarda el texto de la consola en su archivo SQL o pregunta dónde guardarlo.';

  @override
  String get commandSaveFileAsTitle => 'Guardar como';

  @override
  String get commandSaveFileAsDescription =>
      'Guarda el texto de la consola en un archivo SQL nuevo, que la consola edita a partir de entonces.';

  @override
  String get fileTypeSql => 'Archivos SQL';

  @override
  String get unsavedChanges => 'Cambios sin guardar';

  @override
  String get closeUnsavedTitle => '¿Cerrar sin guardar?';

  @override
  String get closeUnsavedWarning =>
      'Se pierden los cambios sin guardar de estos archivos:';

  @override
  String get sqlFileNeedsSource =>
      'Añada primero un origen de datos: un archivo SQL se abre en una consola sobre él.';

  @override
  String get dropFilesHint =>
      'Suelte un archivo SQL o de base de datos para abrirlo';

  @override
  String get commandCloseTabTitle => 'Cerrar pestaña';

  @override
  String get commandCloseTabDescription => 'Cierra la pestaña actual.';

  @override
  String get commandNextTabTitle => 'Pestaña siguiente';

  @override
  String get commandNextTabDescription => 'Pasa a la pestaña siguiente.';

  @override
  String get commandPreviousTabTitle => 'Pestaña anterior';

  @override
  String get commandPreviousTabDescription => 'Pasa a la pestaña anterior.';

  @override
  String get commandRunQueryTitle => 'Ejecutar';

  @override
  String get commandRunQueryDescription =>
      'Ejecuta la sentencia en el cursor. En una pestaña de tabla, envía los cambios pendientes o recarga las filas.';

  @override
  String get commandRunScriptTitle => 'Ejecutar todo';

  @override
  String get commandRunScriptDescription =>
      'Ejecuta todas las sentencias de la consola.';

  @override
  String get commandStopQueryTitle => 'Detener';

  @override
  String get commandStopQueryDescription => 'Detiene la consulta en curso.';

  @override
  String get commandOpenHistoryTitle => 'Historial de consultas';

  @override
  String get commandOpenHistoryDescription =>
      'Muestra las consultas ejecutadas en la consola.';

  @override
  String get commandRefreshSchemaTitle =>
      'Actualizar el árbol de la base de datos';

  @override
  String get commandRefreshSchemaDescription =>
      'Recarga el árbol de la fuente de datos de la pestaña actual.';

  @override
  String get commandToggleSoftWrapTitle => 'Alternar el ajuste de línea';

  @override
  String get commandToggleSoftWrapDescription =>
      'Ajusta las líneas largas del editor SQL o lo desplaza en horizontal.';

  @override
  String get commandFormatSqlTitle => 'Formatear SQL';

  @override
  String get commandFormatSqlDescription =>
      'Dispone la selección, o todo el texto de la consola, para leerlo: cláusulas en líneas propias, listas con un elemento por línea.';

  @override
  String get commandCompactSqlTitle => 'Compactar SQL';

  @override
  String get commandCompactSqlDescription =>
      'Pone cada sentencia de la selección, o de todo el texto de la consola, en una línea.';

  @override
  String get commandExplainPlanTitle => 'Plan de ejecución';

  @override
  String get commandExplainPlanDescription =>
      'Muestra cómo ejecutaría la base de datos la selección o la sentencia en el cursor.';

  @override
  String get consoleNoDatabaseWarning =>
      'Los nombres de tabla sin esquema no se resolverán';

  @override
  String get runThisStatement => 'Ejecutar esta sentencia';

  @override
  String editorLineColumn(int line, int column) {
    return 'Lín $line, col $column';
  }

  @override
  String editorStatementOf(int index, int count, String kind) {
    return 'Sentencia $index de $count · $kind';
  }

  @override
  String get commandOpenSettingsTitle => 'Ajustes';

  @override
  String get commandOpenSettingsDescription => 'Abre los ajustes.';

  @override
  String get commandNextBlockTitle => 'Bloque siguiente';

  @override
  String get commandNextBlockDescription =>
      'Pasa el teclado a la siguiente parte de la ventana: el árbol de bases de datos, las pestañas, la barra de herramientas, el editor, la cuadrícula.';

  @override
  String get commandPreviousBlockTitle => 'Bloque anterior';

  @override
  String get commandPreviousBlockDescription =>
      'Pasa el teclado a la parte anterior de la ventana.';

  @override
  String get commandGoToExplorerTitle => 'Ir al árbol de bases de datos';

  @override
  String get commandGoToExplorerDescription =>
      'Pasa el teclado al árbol de bases de datos y lo muestra si está oculto.';

  @override
  String get commandGoToTabsTitle => 'Ir a las pestañas';

  @override
  String get commandGoToTabsDescription =>
      'Pasa el teclado a la lista de pestañas: las flechas cambian de pestaña, escribir las busca y Enter entra en la pestaña.';

  @override
  String get commandGoToToolbarTitle => 'Ir a la barra de herramientas';

  @override
  String get commandGoToToolbarDescription =>
      'Pasa el teclado al primer botón sobre el contenido de la pestaña; Tab avanza por los botones.';

  @override
  String get commandGoToEditorTitle => 'Ir al editor';

  @override
  String get commandGoToEditorDescription =>
      'Pasa el teclado al editor SQL de la consola, o al filtro de una tabla.';

  @override
  String get commandGoToGridTitle => 'Ir a la cuadrícula';

  @override
  String get commandGoToGridDescription =>
      'Pasa el teclado a la cuadrícula de filas.';

  @override
  String get commandZoomInTitle => 'Acercar';

  @override
  String get commandZoomInDescription => 'Agranda toda la interfaz.';

  @override
  String get commandZoomOutTitle => 'Alejar';

  @override
  String get commandZoomOutDescription => 'Reduce toda la interfaz.';

  @override
  String get commandZoomResetTitle => 'Restablecer zoom';

  @override
  String get commandZoomResetDescription => 'Muestra la interfaz al 100 %.';

  @override
  String get commandShowContextMenuTitle => 'Abrir menú contextual';

  @override
  String get commandShowContextMenuDescription =>
      'Abre el menú del elemento seleccionado, como un clic derecho sobre él.';

  @override
  String get commandAddRowTitle => 'Añadir fila';

  @override
  String get commandAddRowDescription =>
      'Añade una fila a la tabla que se edita.';

  @override
  String get commandDeleteRowsTitle => 'Eliminar filas';

  @override
  String get commandDeleteRowsDescription =>
      'Marca las filas seleccionadas para eliminarlas, o las restaura.';

  @override
  String get commandSetNullTitle => 'Establecer NULL';

  @override
  String get commandSetNullDescription =>
      'Pone NULL en las celdas seleccionadas.';

  @override
  String get commandRevertChangesTitle => 'Revertir cambios';

  @override
  String get commandRevertChangesDescription =>
      'Descarta los cambios pendientes de la tabla.';

  @override
  String get commandSelectAllCellsTitle => 'Seleccionar todas las celdas';

  @override
  String get commandSelectAllCellsDescription =>
      'Selecciona todas las filas y columnas de la cuadrícula.';

  @override
  String get commandCopyCellsTitle => 'Copiar celdas';

  @override
  String get commandCopyCellsDescription =>
      'Copia las celdas seleccionadas, separadas por tabulaciones.';

  @override
  String get commandEditCellTitle => 'Editar celda';

  @override
  String get commandEditCellDescription =>
      'Abre el editor en la celda enfocada.';

  @override
  String get cellMenuCopyAs => 'Copiar como';

  @override
  String get cellMenuFilter => 'Filtrar por valor';

  @override
  String get cellMenuRevertValues => 'Revertir valores';

  @override
  String get cellMenuShowValue => 'Mostrar valor';

  @override
  String cellMenuDuplicateRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Duplicar $count filas',
      one: 'Duplicar fila',
    );
    return '$_temp0';
  }

  @override
  String cellMenuDeleteRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminar $count filas',
      one: 'Eliminar fila',
    );
    return '$_temp0';
  }

  @override
  String cellMenuRestoreRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Restaurar $count filas',
      one: 'Restaurar fila',
    );
    return '$_temp0';
  }

  @override
  String get columnListTooltip => 'Ir a la columna';

  @override
  String get columnListSearchHint => 'Buscar columnas';

  @override
  String get columnListPrimaryKey => 'clave primaria';

  @override
  String get globalSearchHint =>
      'Orígenes de datos, tablas, columnas, pestañas, ajustes';

  @override
  String get globalSearchPrompt =>
      'Escriba para buscar. Tab cambia la categoría.';

  @override
  String get nothingFound => 'No se encontró nada';

  @override
  String globalSearchNotSearched(String sources) {
    return 'Sin buscar: $sources. Sus tablas y columnas se encuentran una vez leídos sus esquemas, por ejemplo al abrirlos en el árbol de bases de datos.';
  }

  @override
  String get searchCategoryAll => 'Todo';

  @override
  String get searchCategoryDataSources => 'Orígenes de datos';

  @override
  String get searchCategoryTables => 'Tablas';

  @override
  String get searchCategoryColumns => 'Columnas';

  @override
  String get searchCategoryTabs => 'Pestañas abiertas';

  @override
  String get searchCategorySettings => 'Ajustes';

  @override
  String get consoleOutputTab => 'Salida de la base de datos';

  @override
  String get consoleHistoryTab => 'Historial';

  @override
  String get historyRunAgain => 'Volver a ejecutar';

  @override
  String get consoleMessagesTab => 'Mensajes';

  @override
  String get consoleOutputTitle => 'Salida';

  @override
  String get consoleMaximizeOutput => 'Maximizar la salida';

  @override
  String get consoleRestoreOutput => 'Restaurar la salida';

  @override
  String consoleSummary(int count, int ms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sentencias',
      one: '1 sentencia',
    );
    return '$_temp0 · $ms ms';
  }

  @override
  String consoleSummaryErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errores',
      one: '1 error',
    );
    return '$_temp0';
  }

  @override
  String consoleRowsMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'filas',
      one: 'fila',
    );
    return '$rows $_temp0';
  }

  @override
  String consoleRowsCutMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'filas',
      one: 'fila',
    );
    return 'primeras $rows $_temp0';
  }

  @override
  String get consoleErrorMeta => 'error';

  @override
  String consoleRowsChanged(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'filas cambiadas',
      one: 'fila cambiada',
    );
    return '$rows $_temp0';
  }

  @override
  String get consoleErrorTitle => 'Error';

  @override
  String consoleErrorCodeTitle(String code) {
    return 'Error $code';
  }

  @override
  String consoleErrorWhere(int index, int line) {
    return 'Sentencia $index, línea $line.';
  }

  @override
  String get consoleErrorBefore => 'Las sentencias anteriores se ejecutaron.';

  @override
  String consoleGoToLine(int line) {
    return 'Ir a la línea $line';
  }

  @override
  String get consoleCopyError => 'Copiar el error';

  @override
  String get consoleNoMessages => 'Aún no hay mensajes';

  @override
  String get consoleHintRun => 'ejecutar la sentencia en el cursor';

  @override
  String get consoleHintRunAll => 'ejecutar todo el script';

  @override
  String get consoleHintExplain => 'mostrar su plan';

  @override
  String get consoleHintGutterRuns => 'en el margen ejecuta una sentencia';

  @override
  String get commandToggleOutputTitle => 'Mostrar u ocultar la salida';

  @override
  String get commandToggleOutputDescription =>
      'Oculta la salida bajo el editor de una consola o la vuelve a mostrar.';

  @override
  String get consoleCutNote =>
      'Después se ejecutaron otras sentencias, así que solo se obtuvo la primera página de filas: ejecútela sola para obtener el resto.';

  @override
  String get consoleHideResults => 'Ocultar los resultados';

  @override
  String get consoleShowResults => 'Mostrar los resultados';

  @override
  String get historyScopeTab => 'Esta pestaña';

  @override
  String get historyScopeDataSource => 'Toda la fuente de datos';

  @override
  String get historyScopeTooltip => 'Qué consultas mostrar';

  @override
  String get columnMenuCopyName => 'Copiar nombre de columna';

  @override
  String get columnMenuPin => 'Fijar columna';

  @override
  String get columnMenuUnpin => 'Desfijar columna';

  @override
  String get columnMenuPinUpTo => 'Fijar columnas hasta aquí';

  @override
  String get columnMenuUnpinAll => 'Desfijar todas las columnas';

  @override
  String get columnMenuHide => 'Ocultar columna';

  @override
  String get columnMenuHideOthers => 'Ocultar las demás columnas';

  @override
  String get columnMenuShowAll => 'Mostrar todas las columnas';

  @override
  String get columnMenuFitToWindow => 'Ajustar columnas a la ventana';

  @override
  String get columnMenuResetWidths => 'Restablecer ancho de columnas';

  @override
  String get columnMenuSortAscending => 'ORDER BY ascendente';

  @override
  String get columnMenuSortDescending => 'ORDER BY descendente';

  @override
  String get tabMenuClose => 'Cerrar';

  @override
  String get tabMenuCloseOthers => 'Cerrar las demás pestañas';

  @override
  String get tabMenuCloseAll => 'Cerrar todas las pestañas';

  @override
  String get tabMenuCloseBelow => 'Cerrar las pestañas de abajo';

  @override
  String get tabMenuCloseRight => 'Cerrar las pestañas a la derecha';

  @override
  String get tabMenuCopyReference => 'Copiar referencia';

  @override
  String get tabMenuPin => 'Fijar pestaña';

  @override
  String get tabMenuUnpin => 'Desfijar pestaña';

  @override
  String get tabMenuReopenClosed => 'Reabrir pestaña cerrada';

  @override
  String get tabMenuExport => 'Exportar datos a un archivo';

  @override
  String get unpinTabTooltip => 'Desfijar';

  @override
  String get commandReopenClosedTabTitle => 'Reabrir pestaña cerrada';

  @override
  String get commandReopenClosedTabDescription =>
      'Vuelve a abrir la última pestaña cerrada.';

  @override
  String get tabMenuUnpinAll => 'Desfijar todas las pestañas';

  @override
  String get actionModifyTable => 'Modificar tabla…';

  @override
  String get actionModifyColumn => 'Modificar columna…';

  @override
  String get actionModifyIndex => 'Modificar índice…';

  @override
  String get actionNew => 'Nuevo';

  @override
  String get actionDrop => 'Eliminar…';

  @override
  String get actionCopyName => 'Copiar nombre';

  @override
  String get copyQualifiedName => 'Nombre cualificado';

  @override
  String get actionTruncate => 'Vaciar…';

  @override
  String dropTableTitle(String name) {
    return '¿Eliminar la tabla $name?';
  }

  @override
  String dropViewTitle(String name) {
    return '¿Eliminar la vista $name?';
  }

  @override
  String truncateTitle(String name) {
    return '¿Eliminar todas las filas de $name?';
  }

  @override
  String get dropTableWarning =>
      'Se elimina la tabla con todas sus filas y se cierran sus pestañas. No se puede deshacer.';

  @override
  String get dropViewWarning =>
      'Se elimina la vista y se cierran sus pestañas. No se puede deshacer.';

  @override
  String get truncateWarning =>
      'La tabla se conserva, se eliminan todas sus filas. No se puede deshacer.';

  @override
  String get dropCascade =>
      'CASCADE: eliminar también todo lo que depende de ella, como vistas y claves foráneas';

  @override
  String get truncateCascade =>
      'CASCADE: eliminar también todas las filas de las tablas que la referencian';

  @override
  String get dropConfirm => 'Eliminar';

  @override
  String get truncateConfirm => 'Vaciar';

  @override
  String removeSourceTitle(String name) {
    return '¿Quitar $name?';
  }

  @override
  String get removeSourceWarning =>
      'La fuente de datos se quita de la lista junto con sus ajustes de conexión y su contraseña guardada. La base de datos no cambia.';

  @override
  String get consoleSourceTooltip =>
      'Origen de datos en el que se ejecutan las consultas';

  @override
  String get consoleWhereTooltip => 'Dónde se ejecutan las consultas';

  @override
  String get consoleDatabaseTooltip =>
      'Base de datos en la que se ejecutan las consultas; USE en una consulta la cambia';

  @override
  String get consoleSchemaTooltip =>
      'Esquema en el que se ejecutan las consultas; SET search_path en una consulta lo cambia';

  @override
  String get consoleNoDatabase => 'Sin base de datos';

  @override
  String structureTabTitle(String name) {
    return 'Modificar $name';
  }

  @override
  String get structureFolderColumns => 'columnas';

  @override
  String get structureFolderKeys => 'claves';

  @override
  String get structureFolderForeignKeys => 'claves foráneas';

  @override
  String get structureFolderIndexes => 'índices';

  @override
  String get structureFolderChecks => 'checks';

  @override
  String get structureFolderTriggers => 'triggers';

  @override
  String get structureKindColumn => 'Columna';

  @override
  String get structureKindKey => 'Clave';

  @override
  String get structureKindForeignKey => 'Clave foránea';

  @override
  String get structureKindIndex => 'Índice';

  @override
  String get structureKindCheck => 'Check';

  @override
  String get structureKindTrigger => 'Trigger';

  @override
  String get structureAdd => 'Añadir';

  @override
  String get structureRemove => 'Quitar';

  @override
  String get structureDuplicate => 'Duplicar';

  @override
  String get structureMoveUp => 'Subir';

  @override
  String get structureMoveDown => 'Bajar';

  @override
  String get structureUnnamed => 'sin nombre';

  @override
  String get structureAutoIncrementTag => 'autoincremento';

  @override
  String get structureName => 'Nombre';

  @override
  String get structureComment => 'Comentario';

  @override
  String get structureEngine => 'Motor';

  @override
  String get structureCollation => 'Intercalación';

  @override
  String get structureNextAutoIncrement => 'Siguiente autoincremento';

  @override
  String get structureOptions => 'Opciones';

  @override
  String get structureDataType => 'Tipo de datos';

  @override
  String get structureNotNull => 'Not null';

  @override
  String get structureAutoIncrement => 'Autoincremento';

  @override
  String get structureColumnKind => 'Tipo de columna';

  @override
  String get structureColumnKindNormal => 'Normal';

  @override
  String get structureColumnKindVirtual => 'Generada, virtual';

  @override
  String get structureColumnKindStored => 'Generada, almacenada';

  @override
  String get structureDefault => 'Expresión por defecto';

  @override
  String get structureExpression => 'Expresión';

  @override
  String get structureHidden => 'Oculta';

  @override
  String get structureOnUpdate => 'Al actualizar';

  @override
  String get structureColumns => 'Columnas';

  @override
  String get structurePrimaryKey => 'Clave primaria';

  @override
  String get structureUnique => 'Único';

  @override
  String get structureTargetTable => 'Tabla de destino';

  @override
  String get structureTargetColumns => 'Columnas de destino';

  @override
  String get structureOnDelete => 'Al eliminar';

  @override
  String get structureCondition => 'Condición';

  @override
  String get structureTiming => 'Momento';

  @override
  String get structureEvents => 'Eventos';

  @override
  String get structureForEachRow => 'Para cada fila';

  @override
  String get structureBody => 'Cuerpo';

  @override
  String get structureAddColumnTo => 'Añadir una columna';

  @override
  String structureRemoveColumnFrom(String column) {
    return 'Quitar $column';
  }

  @override
  String get structurePreview => 'Vista previa';

  @override
  String get structureNoChanges => 'Sin cambios';

  @override
  String get structureExecute => 'Ejecutar';

  @override
  String get structureOpenInConsole => 'Abrir en consola';

  @override
  String get structureReset => 'Restablecer';

  @override
  String structureConnectFailed(String error) {
    return 'No se pudo conectar: $error';
  }

  @override
  String get hintRequired => 'obligatorio';

  @override
  String get hintNone => 'ninguno';

  @override
  String get hintDatabaseDefault => 'predeterminado de la base de datos';

  @override
  String get hintNamedByDatabase => 'nombre asignado por la base de datos';

  @override
  String get hintNoDefault => 'sin valor predeterminado';

  @override
  String get hintNoPassword => 'sin contraseña';

  @override
  String get hintEmptyString => 'cadena vacía';

  @override
  String get structureSearchHint => 'Buscar en la estructura';

  @override
  String gridSemanticsLabel(int rows, int columns) {
    return 'Filas: $rows, columnas: $columns';
  }

  @override
  String gridCellSemantics(int row, String column, String value) {
    return 'Fila $row, $column: $value';
  }

  @override
  String get settingsCategoryPrivacy => 'Privacidad';

  @override
  String get settingPrivacyPolicyTitle => 'Política de privacidad';

  @override
  String get settingPrivacyPolicyDescription =>
      'Qué guarda Rosebase en este equipo y qué envía por la red. La política está en inglés.';

  @override
  String get settingPrivacyPolicyKeywords =>
      'privacidad, política, datos, datos personales, telemetría, rastreo, estadísticas, registros, contraseñas, red, RGPD';

  @override
  String get readPrivacyPolicy => 'Leer';

  @override
  String get privacyPolicyUnreadable =>
      'No se pudo leer la política de los archivos de la aplicación.';

  @override
  String cannotOpenLink(String url) {
    return 'El escritorio no pudo abrir $url.';
  }

  @override
  String get settingsCategoryAbout => 'Acerca de';

  @override
  String get settingVersionTitle => 'Versión';

  @override
  String get settingVersionDescription =>
      'La versión de Rosebase en ejecución. Cópiela junto con la del sistema para informar de un problema.';

  @override
  String get settingVersionKeywords =>
      'versión, compilación, lanzamiento, acerca de';

  @override
  String updateButton(String version) {
    return 'Actualizar a $version';
  }

  @override
  String updateRunningVersion(String version) {
    return 'Tiene la versión $version.';
  }

  @override
  String get updateDownload => 'Descargar';

  @override
  String get updateReleasePage => 'Página de la versión';

  @override
  String get updateHowToAppImage =>
      'Descargue la nueva AppImage e iníciela en lugar de esta.';

  @override
  String updateHowToDeb(String file) {
    return 'Descargue el paquete e instálelo sobre este: `sudo apt install ./$file`';
  }

  @override
  String updateHowToFlatpak(String file) {
    return 'Descargue el paquete e instálelo sobre este: `flatpak install ./$file`';
  }

  @override
  String get updateHowToNix =>
      'Rosebase proviene de un flake de Nix: actualice su entrada (`nix flake update`) y vuelva a compilar.';

  @override
  String get updateHowToArchive =>
      'Descargue el archivo comprimido y descomprímalo en lugar de este.';

  @override
  String get updateHowToMac =>
      'Descargue la imagen de disco y arrastre Rosebase a Aplicaciones para reemplazar esta.';

  @override
  String get updateHowToWindows =>
      'Descargue el instalador y ejecútelo: reemplaza esta versión.';

  @override
  String get settingUpdatesTitle => 'Actualizaciones';

  @override
  String get settingUpdatesDescription =>
      'Rosebase consulta a GitHub si hay versiones nuevas al iniciarse y una vez al día, y muestra una más reciente en su cabecera. Una alfa o beta solo se ofrece a quien ya usa una.';

  @override
  String get settingUpdatesKeywords =>
      'actualización, nueva versión, versión, comprobar, descargar';

  @override
  String get updateUpToDate => 'Esta es la última versión.';

  @override
  String get updateCheckFailed =>
      'No se pudo conectar con GitHub para buscar actualizaciones.';

  @override
  String get updateChecking => 'Buscando actualizaciones…';

  @override
  String get checkForUpdatesNow => 'Comprobar ahora';

  @override
  String get settingsCategoryBackup => 'Copia de seguridad';

  @override
  String get settingSettingsFileTitle => 'Archivo de ajustes';

  @override
  String get settingSettingsFileDescription =>
      'Guarda los ajustes y los atajos de teclado en un archivo, o los toma de uno, como uno guardado en otro equipo. No incluye orígenes de datos, contraseñas, historial de consultas ni pestañas abiertas.';

  @override
  String get settingSettingsFileKeywords =>
      'exportar, importar, transferir, mover, copiar, copia de seguridad, archivo, atajos';

  @override
  String get settingsExport => 'Exportar…';

  @override
  String get settingsImport => 'Importar…';

  @override
  String get settingsRestore => 'Deshacer la importación';

  @override
  String get settingsRestored =>
      'Se han recuperado los ajustes de antes de la importación.';

  @override
  String get settingsFileType => 'Ajustes de Rosebase';

  @override
  String settingsExported(String path) {
    return 'Ajustes guardados en $path';
  }

  @override
  String get settingsNotSettingsFile =>
      'no es un archivo de ajustes de Rosebase';

  @override
  String settingsOtherApp(String app) {
    return 'contiene los ajustes de $app';
  }

  @override
  String settingsNewer(String version) {
    return 'lo guardó Rosebase $version, que es más reciente que esta: actualice Rosebase para importarlo';
  }

  @override
  String get settingsSame => 'El archivo contiene los ajustes que ya tiene.';

  @override
  String get settingsImportTitle => '¿Importar los ajustes?';

  @override
  String get settingsImportWarning =>
      'Sus ajustes actuales se conservan hasta la próxima importación: «Deshacer la importación» los recupera.';

  @override
  String get settingsImportConfirm => 'Importar';

  @override
  String get settingsImportChanges => 'Cambian estos ajustes:';

  @override
  String get settingsImported => 'Ajustes importados.';

  @override
  String get settingGistTitle => 'GitHub Gist';

  @override
  String get settingGistDescription =>
      'Guarda el archivo de ajustes en un gist secreto de su cuenta de GitHub y lo restaura desde allí, por ejemplo en otro equipo. Un gist secreto no aparece en listas ni búsquedas, pero cualquiera con su enlace puede leerlo; no contiene orígenes de datos ni contraseñas.';

  @override
  String get settingGistKeywords =>
      'github, gist, copia de seguridad, nube, sincronizar, restaurar, iniciar sesión';

  @override
  String get gistSignIn => 'Iniciar sesión en GitHub…';

  @override
  String gistSignedIn(String login) {
    return 'Sesión iniciada en GitHub como $login';
  }

  @override
  String get gistSave => 'Guardar en el gist';

  @override
  String get gistRestore => 'Restaurar desde el gist…';

  @override
  String get gistSignOut => 'Cerrar sesión';

  @override
  String get gistSaved => 'Ajustes guardados en su gist secreto.';

  @override
  String get gistEmpty =>
      'Esta cuenta de GitHub aún no tiene un gist de ajustes: guarde en él primero.';

  @override
  String gistNotRead(String reason) {
    return 'No se puede leer el gist: $reason';
  }

  @override
  String get gistFailed =>
      'No se pudo conectar con GitHub. Inténtelo más tarde.';

  @override
  String get gistSignInAgain =>
      'GitHub ya no acepta esta sesión: vuelva a iniciar sesión.';

  @override
  String get gistSignedOut =>
      'Sesión de GitHub cerrada. El gist sigue en su cuenta.';

  @override
  String get gitHubSignInTitle => 'Iniciar sesión en GitHub';

  @override
  String get gitHubSignInSteps =>
      'Abra GitHub e introduzca allí este código. Rosebase solo pide leer y escribir sus gists.';

  @override
  String get gitHubCopyCode => 'Copiar código';

  @override
  String get gitHubOpen => 'Abrir GitHub';

  @override
  String get gitHubConnecting => 'Pidiendo un código a GitHub…';

  @override
  String get gitHubWaiting =>
      'Esperando a que se introduzca el código en GitHub…';

  @override
  String get gitHubDenied => 'El inicio de sesión se rechazó en GitHub.';

  @override
  String get gitHubExpired =>
      'El código caducó antes de introducirse: cancele y vuelva a iniciar sesión.';

  @override
  String get updateInstall => 'Instalar y reiniciar';

  @override
  String get updateHowToSelf =>
      'Rosebase descarga la nueva versión, comprueba que es la de la publicación, la pone en lugar de esta y se reinicia.';

  @override
  String get updateDownloading => 'Descargando la nueva versión…';

  @override
  String get updateRestarting => 'Reiniciando…';

  @override
  String get updateHowToDownloadSelf =>
      'Rosebase descarga la nueva versión en tu carpeta de descargas, comprueba que es la de la versión publicada y te da el comando que la instala.';

  @override
  String get updateDownloaded =>
      'La nueva versión está descargada y comprobada. Instálala con este comando en una terminal y luego reinicia Rosebase:';

  @override
  String get updateCommandCopied => 'Copiado';

  @override
  String get updateDownloadInBrowser => 'Descargar en el navegador';

  @override
  String get updateFailedUnsaved =>
      'Rosebase no puede guardar la nueva versión en tu carpeta de descargas. Descárgala en el navegador.';

  @override
  String get updateFailedNetwork =>
      'No se pudo descargar la nueva versión. Inténtelo de nuevo o descárguela usted mismo.';

  @override
  String get updateFailedRejected =>
      'La descarga no coincide con la firma de la versión, así que no se instaló. Descargue la nueva versión desde la página de la versión.';

  @override
  String get updateFailedUnwritable =>
      'Rosebase no puede escribir en la carpeta donde está instalado. Descargue la nueva versión usted mismo.';

  @override
  String get updateFailedInstall =>
      'No se pudo instalar la nueva versión. Descárguela usted mismo.';

  @override
  String get updateFailedRestart =>
      'La nueva versión está instalada: vuelva a iniciar Rosebase para usarla.';

  @override
  String versionWithBuild(String version, String build) {
    return '$version, compilación $build';
  }

  @override
  String get copyVersionTooltip => 'Copiar la versión y el sistema';

  @override
  String get versionCopied => 'Versión y sistema copiados';

  @override
  String get settingChangelogTitle => 'Registro de cambios';

  @override
  String get settingChangelogDescription =>
      'Qué cambió en cada versión, en GitHub.';

  @override
  String get settingChangelogKeywords =>
      'registro de cambios, cambios, notas de la versión, novedades, historial';

  @override
  String get settingIssuesTitle => 'Incidencias';

  @override
  String get settingIssuesDescription =>
      'Informe de un problema o proponga una función en GitHub.';

  @override
  String get settingIssuesKeywords =>
      'incidencias, error, fallo, problema, informar, comentarios, petición, soporte';

  @override
  String get settingLicencesTitle => 'Licencias';

  @override
  String get settingLicencesDescription =>
      'Rosebase es de código abierto bajo la licencia MIT y se construye con paquetes de código abierto, cada uno con su propia licencia.';

  @override
  String get settingLicencesKeywords =>
      'licencia, código abierto, MIT, derechos de autor, legal, terceros';

  @override
  String get showLicences => 'Mostrar';

  @override
  String get openLinkButton => 'Abrir';

  @override
  String get settingReportProblemTitle => 'Informar de un problema';

  @override
  String get settingReportProblemDescription =>
      'Abre un informe de error en GitHub con la versión y el sistema rellenados. El registro se incluye solo si lo añade después de verlo.';

  @override
  String get settingReportProblemKeywords =>
      'informar, problema, error, fallo, cierre, registro, comentarios, incidencia';

  @override
  String get reportProblemButton => 'Informar…';

  @override
  String get reportProblemIntro =>
      'Abre el formulario de informe de errores en GitHub con lo que aparece abajo. El navegador lo envía a GitHub al abrir la página; el informe se publica solo cuando lo envía allí, y las incidencias son públicas.';

  @override
  String get reportVersionLabel => 'Versión';

  @override
  String get reportSystemLabel => 'Sistema';

  @override
  String get reportAddLog => 'Añadir el registro tal como se muestra';

  @override
  String reportLogFits(int shown, int total) {
    return 'Las últimas $shown de las $total líneas del registro caben en el informe. Para enviarlo entero, adjunte los archivos de la carpeta del registro.';
  }

  @override
  String get openLogFolder => 'Abrir la carpeta del registro';

  @override
  String get openOnGitHub => 'Abrir en GitHub';

  @override
  String get logUnreadable => 'No se pudo leer el registro.';

  @override
  String get logEmpty => 'El registro está vacío.';

  @override
  String get sshTunnel => 'Conectar a través de un túnel SSH';

  @override
  String get sshTunnelHint =>
      'El host y el puerto de arriba son los que ve el servidor SSH.';

  @override
  String get fieldSshHost => 'Host SSH';

  @override
  String get fieldSshPort => 'Puerto SSH';

  @override
  String get fieldSshUser => 'Usuario SSH';

  @override
  String get fieldSshAuth => 'Iniciar sesión con';

  @override
  String get sshAuthPassword => 'Contraseña';

  @override
  String get sshAuthKey => 'Archivo de clave';

  @override
  String get sshAuthAgent => 'Agente SSH';

  @override
  String get fieldKeyFile => 'Archivo de clave';

  @override
  String get chooseKeyFile => 'Elegir un archivo de clave';

  @override
  String get fieldSshPassword => 'Contraseña SSH';

  @override
  String get fieldPassphrase => 'Frase de contraseña de la clave';

  @override
  String get hintNoPassphrase => 'sin frase de contraseña';

  @override
  String get sshAgentNote =>
      'Inicia sesión con las claves del agente SSH en ejecución.';

  @override
  String get secretsInKeyring =>
      'Las contraseñas y la frase de contraseña de la clave se guardan en el llavero del escritorio.';

  @override
  String get sshVerifyFullUnsupported =>
      'verify-full no puede comprobar el certificado a través de un túnel SSH: elija require.';

  @override
  String trustedHostKey(String key) {
    return 'Clave de host de confianza: $key';
  }

  @override
  String get forgetHostKey => 'Olvidar';

  @override
  String hostKeyTitle(String server) {
    return '¿Confiar en el servidor SSH $server?';
  }

  @override
  String get hostKeyWarning =>
      'Su clave de host aún no se conoce. Compare la huella de abajo con la que le dé el administrador del servidor: si no coinciden, alguien podría estar entre usted y el servidor.';

  @override
  String get hostKeyTrust => 'Confiar y conectar';

  @override
  String connectionLostNotice(String reason) {
    return 'Se perdió la conexión ($reason). La siguiente consulta vuelve a conectarse; lo que tenía su sesión, como una transacción abierta o el esquema al que cambió, se ha perdido.';
  }

  @override
  String lostBeforeCommit(String reason) {
    return 'Se perdió la conexión antes de confirmar los cambios ($reason), así que el servidor los revirtió: no se escribió nada. Los cambios siguen aquí; Enviar vuelve a conectarse.';
  }

  @override
  String lostDuringCommit(String reason) {
    return 'Se perdió la conexión mientras se confirmaban los cambios ($reason): puede que se hayan escrito o no. Recargue las filas para comprobarlo antes de enviar de nuevo, lo que podría escribirlos dos veces.';
  }

  @override
  String lostTransaction(String reason) {
    return 'Se perdió la conexión ($reason) y el servidor revirtió la transacción abierta: los cambios enviados en ella no están en la base de datos. Los cambios que aún se muestran tampoco están escritos; Enviar vuelve a conectarse e inicia una transacción nueva.';
  }

  @override
  String get changesMayBeWritten => 'Puede que los cambios se hayan escrito';

  @override
  String get transactionRolledBack => 'Transacción revertida';

  @override
  String structureLostUnchanged(String reason) {
    return 'Se perdió la conexión antes de confirmar los cambios ($reason): la tabla no ha cambiado. Ejecutar vuelve a conectarse.';
  }

  @override
  String structureLostCommit(String reason) {
    return 'Se perdió la conexión mientras se confirmaban los cambios ($reason): puede que se hayan aplicado o no. La tabla se volvió a leer; compárela con lo que pretendía.';
  }

  @override
  String structureLostPartly(int applied, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      applied,
      locale: localeName,
      other: 'después de aplicarse $applied sentencias',
      one: 'después de aplicarse 1 sentencia',
      zero: 'antes de que se aplicara ninguna sentencia',
    );
    return 'Se perdió la conexión ($reason) $_temp0; la tabla se volvió a leer. Puede que esta sentencia se haya aplicado o no:';
  }

  @override
  String get structureNotRun => 'Estas no se ejecutaron:';

  @override
  String structureAppliedBefore(String driver) {
    return '$driver confirma cada sentencia: las anteriores a esta se aplicaron y la tabla se volvió a leer.';
  }

  @override
  String get readOnlySource => 'Solo lectura';

  @override
  String get readOnlySourceHint =>
      'La base de datos rechaza los cambios, para que nada se cambie por accidente. Una consola puede desactivarlo con SQL; solo los permisos del usuario lo impiden.';

  @override
  String get readOnlySourceTooltip =>
      'Solo lectura: la base de datos rechaza los cambios';

  @override
  String get readOnlyDetail => 'solo lectura';

  @override
  String get readOnlySourceBlocked =>
      'La fuente de datos es de solo lectura: aquí no se pueden cambiar ni importar sus filas.';

  @override
  String get readOnlyStructure =>
      'La fuente de datos es de solo lectura: los cambios se pueden preparar y abrir en una consola, pero no ejecutar aquí.';

  @override
  String get actionMakeReadOnly => 'Hacer de solo lectura';

  @override
  String get actionAllowChanges => 'Permitir cambios';

  @override
  String get actionColour => 'Color';

  @override
  String get colourNone => 'Ninguno';

  @override
  String get colourRed => 'Rojo';

  @override
  String get colourOrange => 'Naranja';

  @override
  String get colourYellow => 'Amarillo';

  @override
  String get colourGreen => 'Verde';

  @override
  String get colourTeal => 'Verde azulado';

  @override
  String get colourBlue => 'Azul';

  @override
  String get colourPurple => 'Morado';

  @override
  String get colourPink => 'Rosa';

  @override
  String get colourGrey => 'Gris';

  @override
  String dropSchemaTitle(String name) {
    return '¿Eliminar el esquema $name?';
  }

  @override
  String dropDatabaseTitle(String name) {
    return '¿Eliminar la base de datos $name?';
  }

  @override
  String get dropSchemaWarning =>
      'El esquema se elimina en el servidor y se cierran las pestañas de sus tablas. No se puede deshacer.';

  @override
  String get dropDatabaseWarning =>
      'La base de datos se elimina en el servidor con todas sus tablas y filas, y se cierran sus pestañas. No se puede deshacer.';

  @override
  String dropDefaultDatabaseWarning(String name) {
    return '$name es la base de datos predeterminada de la fuente de datos, que se quedará sin ninguna.';
  }

  @override
  String get dropSchemaCascade =>
      'CASCADE: eliminar también todo su contenido y lo que depende de él. Sin esto, solo se puede eliminar un esquema vacío';

  @override
  String dropTablesTitle(int count) {
    return '¿Eliminar las tablas seleccionadas ($count)?';
  }

  @override
  String dropViewsTitle(int count) {
    return '¿Eliminar las vistas seleccionadas ($count)?';
  }

  @override
  String dropTablesAndViewsTitle(int count) {
    return '¿Eliminar las tablas y vistas seleccionadas ($count)?';
  }

  @override
  String dropSchemasTitle(int count) {
    return '¿Eliminar los esquemas seleccionados ($count)?';
  }

  @override
  String dropDatabasesTitle(int count) {
    return '¿Eliminar las bases de datos seleccionadas ($count)?';
  }

  @override
  String truncateTablesTitle(int count) {
    return '¿Eliminar todas las filas de las tablas seleccionadas ($count)?';
  }

  @override
  String removeSourcesTitle(int count) {
    return '¿Quitar las fuentes de datos seleccionadas ($count)?';
  }

  @override
  String get dropSeveralWarning =>
      'Se eliminan con todo su contenido y se cierran sus pestañas. No se puede deshacer.';

  @override
  String get truncateSeveralWarning =>
      'Las tablas se conservan, se eliminan todas sus filas. No se puede deshacer.';

  @override
  String get removeSourcesWarning =>
      'Las fuentes de datos se quitan de la lista junto con sus ajustes de conexión y sus contraseñas guardadas. Las bases de datos no cambian.';

  @override
  String changePartlyMade(int done, int total) {
    return 'Hecho: $done de $total. Aquí se muestran las sentencias pendientes.';
  }

  @override
  String tableNotWritable(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'calculatedColumns':
          'Esta tabla tiene columnas calculadas, que aquí no se escriben.',
      'columnType':
          'Esta tabla tiene una columna de un tipo que aquí no se escribe.',
      'oldFormat': 'Los archivos de Access 97 no se modifican aquí.',
      'openInAccess': 'Access tiene este archivo abierto; ciérrelo allí para modificarlo aquí.',
      'linkedTable': 'Esta tabla está vinculada desde otro archivo, que aquí se lee pero no se modifica.',
      'other': 'Los archivos de Access 97 no se modifican aquí.',
    });
    return '$_temp0';
  }

  @override
  String structureNotAltered(String driver) {
    return 'Las definiciones de tablas de los archivos de $driver no se modifican aquí: los cambios se pueden preparar y abrir en una consola.';
  }

  @override
  String get treeForms => 'Formularios';

  @override
  String get formFirstRecord => 'Primer registro';

  @override
  String get formPreviousRecord => 'Registro anterior';

  @override
  String get formNextRecord => 'Registro siguiente';

  @override
  String get formLastRecord => 'Último registro';

  @override
  String formRecordOf(int current, int count) {
    return 'Registro $current de $count';
  }

  @override
  String formReadOnly(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'form': 'El propio formulario no permite ediciones.',
      'source': 'Los registros del formulario no son filas de una tabla de este archivo, así que solo se muestran.',
      'noKey': 'La clave principal de la tabla del formulario no está entre sus campos, así que las filas no se pueden localizar para modificarlas.',
      'other': 'La tabla del formulario no se puede modificar aquí, o el origen de datos es de solo lectura.',
    });
    return '$_temp0';
  }

  @override
  String formVbaNotRun(String handler) {
    return 'Esto ejecuta código VBA ($handler), que aquí no se ejecuta.';
  }

  @override
  String formActionNotRun(String action) {
    return 'La acción de macro $action no se ejecuta aquí.';
  }

  @override
  String formMacroFailed(String message) {
    return 'No se pudo ejecutar la macro: $message';
  }

  @override
  String get formNewRecord => 'Nuevo registro';

  @override
  String get formNewRecordShown => 'Nuevo registro';

  @override
  String get formSaveRecord => 'Guardar registro';

  @override
  String get formCancelRecord => 'Descartar el nuevo registro';

  @override
  String get formDeleteRecord => 'Eliminar registro';

  @override
  String formDeleteRecordTitle(String table) {
    return '¿Eliminar este registro de $table?';
  }

  @override
  String get formDeleteRecordWarning =>
      'La fila se elimina del archivo de inmediato y no se puede recuperar.';

  @override
  String get treeModules => 'Módulos';

  @override
  String get vbaShownNotRun => 'El código VBA se muestra aquí, no se ejecuta.';

  @override
  String vbaModuleMissing(String module) {
    return 'El archivo no tiene un módulo VBA llamado $module.';
  }

  @override
  String vbaProcedureMissing(String procedure) {
    return 'El VBA del archivo no tiene el procedimiento $procedure.';
  }

  @override
  String get vbaOpenModule => 'Abrir módulo';

  @override
  String vbaCodeTitle(String procedure) {
    return 'VBA: $procedure';
  }

  @override
  String get treeReports => 'Informes';

  @override
  String get reportRefresh => 'Volver a paginar';

  @override
  String get reportZoomOut => 'Alejar';

  @override
  String get reportZoomIn => 'Acercar';

  @override
  String get reportFitWidth => 'Ajustar al ancho';

  @override
  String reportPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$_temp0';
  }

  @override
  String reportErrors(int count, String reasons) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'No se pudieron calcular $count expresiones; sus controles muestran #Error:',
      one: 'No se pudo calcular una expresión; sus controles muestran #Error:',
    );
    return '$_temp0\n$reasons';
  }

  @override
  String reportPageLabel(int number) {
    return 'Página $number';
  }

  @override
  String get macroChangeTitle => '¿Ejecutar una instrucción que cambia filas?';

  @override
  String get macroChangeWarning =>
      'La macro del formulario la ejecuta en el archivo de inmediato; las filas que cambia no se pueden restaurar.';

  @override
  String get macroChangeRun => 'Ejecutar';

  @override
  String passwordTitle(String name) {
    return 'Contraseña de $name';
  }

  @override
  String get passwordWrong => 'Esta contraseña no abre el archivo.';

  @override
  String get passwordRemember => 'Recordar en el llavero del escritorio';

  @override
  String get passwordOpen => 'Abrir';

  @override
  String get cellMenuAttachFile => 'Adjuntar un archivo…';

  @override
  String get cellMenuSaveAttachments => 'Guardar los adjuntos…';

  @override
  String attachmentsSaved(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos guardados en $folder',
      one: '1 archivo guardado en $folder',
    );
    return '$_temp0';
  }

  @override
  String get fontBuiltIn => 'integrada';

  @override
  String get fontDesktop => 'fuente del escritorio';

  @override
  String get commandFieldHint => 'Ir a una tabla, pestaña o ajuste…';

  @override
  String get statusCommands => 'Comandos';

  @override
  String get statusTransactionOpen => 'Transacción abierta';

  @override
  String get explorerTitle => 'Fuentes de datos';

  @override
  String get readOnlyTag => 'RO';

  @override
  String get sshTag => 'SSH';

  @override
  String get sshTagTooltip => 'Se conecta a través de un túnel SSH';

  @override
  String get sourceConnected => 'Conectado';

  @override
  String get sourceNotConnected => 'Sin conectar';

  @override
  String sourcesActive(int count) {
    return '$count activas';
  }

  @override
  String pendingChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cambios sin guardar',
      one: '1 cambio sin guardar',
    );
    return '$_temp0';
  }

  @override
  String pendingCells(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count celdas',
      one: '1 celda',
    );
    return '$_temp0';
  }

  @override
  String pendingAddedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filas nuevas',
      one: '1 fila nueva',
    );
    return '$_temp0';
  }

  @override
  String pendingDeletedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filas eliminadas',
      one: '1 fila eliminada',
    );
    return '$_temp0';
  }

  @override
  String get showSqlButton => 'Ver SQL';

  @override
  String get revertButton => 'Revertir';

  @override
  String get pendingTabTooltip => 'Cambios aún sin enviar';

  @override
  String get settingsAppearanceDescription =>
      'Tema, colores, fuentes y tamaño de la interfaz. Los cambios se aplican al momento.';

  @override
  String get settingsTabsDescription => 'Dónde están las pestañas.';

  @override
  String get settingsDataViewsDescription =>
      'Cómo muestra las filas la cuadrícula.';

  @override
  String get settingsEditorDescription => 'Fuente del editor SQL.';

  @override
  String get settingsKeymapDescription =>
      'Las teclas de cada comando. Un comando puede tener varias; pulse una en la búsqueda para encontrar su comando.';

  @override
  String get settingsBackupDescription =>
      'Sus ajustes en un archivo propio, para guardarlos o llevarlos a otro equipo.';

  @override
  String get settingsPrivacyDescription =>
      'Qué guarda la aplicación en su equipo y qué envía.';

  @override
  String get settingsAboutDescription =>
      'La versión, sus actualizaciones y dónde informar de un problema.';

  @override
  String get settingChanged => 'cambiado';

  @override
  String get settingResetTooltip => 'Volver al valor predeterminado';

  @override
  String get settingsChangedNote =>
      'Los ajustes cambiados están marcados; cada marca devuelve el valor predeterminado.';

  @override
  String get settingsResetAll => 'Restablecer todo';

  @override
  String settingsResetAllTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Restablecer $count ajustes a sus valores predeterminados?',
      one: '¿Restablecer 1 ajuste a su valor predeterminado?',
    );
    return '$_temp0';
  }

  @override
  String get settingsResetAllWarning => 'Se pierden los valores que eligió.';

  @override
  String columnCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count columnas',
      one: '1 columna',
    );
    return '$_temp0';
  }

  @override
  String get primaryKeyTooltip => 'Clave primaria';

  @override
  String get foreignKeyTooltip => 'Clave foránea';

  @override
  String get noRelations =>
      'Ninguna tabla hace referencia a esta, y esta no hace referencia a ninguna.';

  @override
  String get referencesTitle => 'Hace referencia a';

  @override
  String get referencedByTitle => 'Referenciada por';

  @override
  String get structureTitle => 'Estructura';

  @override
  String get relationsTitle => 'Relaciones';

  @override
  String get searchKeySelect => 'elegir';

  @override
  String get searchKeyOpen => 'abrir';

  @override
  String get searchKeyNextCategory => 'siguiente categoría';

  @override
  String get actionPinTable => 'Fijar arriba';

  @override
  String get actionUnpinTable => 'Desfijar';

  @override
  String get settingConfirmSubmitTitle => 'Confirmar antes de enviar';

  @override
  String get settingConfirmSubmitDescription =>
      'Muestra las sentencias que escriben los cambios de una tabla antes de ejecutarlas.';

  @override
  String get settingConfirmSubmitKeywords =>
      'guardar,commit,sql,vista previa,confirmar';

  @override
  String confirmSubmitTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Ejecutar $count sentencias?',
      one: '¿Ejecutar 1 sentencia?',
    );
    return '$_temp0';
  }

  @override
  String get confirmSubmitWarning =>
      'Escriben los cambios en la base de datos.';

  @override
  String get menuFile => 'Archivo';

  @override
  String get menuEdit => 'Editar';

  @override
  String get menuView => 'Ver';

  @override
  String get menuQuery => 'Consulta';

  @override
  String get menuWindow => 'Ventana';

  @override
  String get settingsCategoryExplorer => 'Árbol de la base de datos';

  @override
  String get settingsExplorerDescription =>
      'Cómo muestra el árbol de la izquierda las fuentes de datos y su contenido.';

  @override
  String get settingGroupTablesTitle => 'Agrupar tablas por prefijo';

  @override
  String get settingGroupTablesDescription =>
      'Una carpeta de 30 tablas o más agrupa las que empiezan igual, como members_….';

  @override
  String get settingGroupTablesKeywords => 'prefijo,grupo,carpeta,árbol,tablas';

  @override
  String get settingGroupTabsTitle => 'Agrupar pestañas por fuente de datos';

  @override
  String get settingGroupTabsDescription =>
      'Las pestañas de cada fuente de datos en la columna llevan su nombre encima.';

  @override
  String get settingGroupTabsKeywords =>
      'grupo,fuente de datos,conexión,pestañas,columna,título';

  @override
  String get settingGroupTabsOnlyInColumn =>
      'Solo para pestañas en una columna a la derecha: ponga la posición de las pestañas en «Derecha».';

  @override
  String get settingWindowButtonsTitle => 'Botones de la ventana';

  @override
  String get settingWindowButtonsDescription =>
      'Los botones de la barra de título. En un gestor de ventanas en mosaico las ventanas rara vez se minimizan o maximizan, y puede bastar con Cerrar.';

  @override
  String get settingWindowButtonsKeywords =>
      'barra de título, minimizar, maximizar, cerrar, ocultar, mosaico, gestor de ventanas, niri, sway, hyprland';

  @override
  String get settingWindowButtonsDesktopBar =>
      'El escritorio dibuja la barra de título de esta ventana y sus botones.';
}
