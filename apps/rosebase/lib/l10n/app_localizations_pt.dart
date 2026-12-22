// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get settingsCategoryAppearance => 'Aparência';

  @override
  String get settingsCategoryTabs => 'Abas';

  @override
  String get settingsCategoryDataViews => 'Visualização de dados';

  @override
  String get settingsCategoryEditor => 'Editor SQL';

  @override
  String get systemDefault => 'Padrão do sistema';

  @override
  String get settingLanguageTitle => 'Idioma';

  @override
  String get settingLanguageDescription =>
      'O idioma da interface. Padrão do sistema segue o idioma do desktop.';

  @override
  String get settingLanguageKeywords =>
      'idioma, língua, tradução, localização, idioma da interface';

  @override
  String get settingThemeTitle => 'Tema';

  @override
  String get settingThemeDescription =>
      'Cores claras ou escuras, ou as que o sistema usar.';

  @override
  String get settingThemeKeywords =>
      'cor, modo escuro, tema escuro, noturno, esquema';

  @override
  String get themeModeSystem => 'Sistema';

  @override
  String get themeModeLight => 'Claro';

  @override
  String get themeModeDark => 'Escuro';

  @override
  String get settingLightSchemeTitle => 'Esquema de cores claro';

  @override
  String get settingLightSchemeDescription =>
      'Cores da interface, da grade de dados e do editor SQL no tema claro.';

  @override
  String get settingDarkSchemeTitle => 'Esquema de cores escuro';

  @override
  String get settingDarkSchemeDescription =>
      'Cores da interface, da grade de dados e do editor SQL no tema escuro.';

  @override
  String get settingSchemeKeywords => 'cor, paleta, sintaxe, destaque, realce';

  @override
  String get settingHighContrastTitle => 'Alto contraste';

  @override
  String get settingHighContrastDescription =>
      'Aumenta o contraste de textos, linhas e cores de sintaxe em qualquer esquema de cores.';

  @override
  String get settingHighContrastKeywords =>
      'contraste, acessibilidade, legibilidade, cor, baixa visão';

  @override
  String get settingInterfaceFontTitle => 'Fonte da interface';

  @override
  String get settingInterfaceFontDescription =>
      'Painéis, separadores, menus e caixas de diálogo. Por omissão Inter, incluído na aplicação.';

  @override
  String get settingFontKeywords => 'fonte, tipo de letra, família, texto';

  @override
  String get settingInterfaceFontSizeTitle => 'Tamanho da fonte da interface';

  @override
  String settingInterfaceFontSizeDescription(int min, int max) {
    return 'Painéis, abas, menus e diálogos, de $min a $max; as tabelas e o editor SQL têm o seu próprio.';
  }

  @override
  String get settingFontSizeKeywords =>
      'tamanho, texto, fonte, pontos, maior, menor';

  @override
  String get settingInterfaceScaleTitle => 'Escala da interface';

  @override
  String get settingInterfaceScaleDescription =>
      'O tamanho de toda a interface.';

  @override
  String settingInterfaceScaleDescriptionWithKeys(
    String zoomIn,
    String zoomOut,
    String reset,
  ) {
    return 'O tamanho de toda a interface. $zoomIn e $zoomOut aproximam e afastam, $reset redefine.';
  }

  @override
  String get settingInterfaceScaleKeywords =>
      'zoom, ampliar, escala, dpi, maior, menor';

  @override
  String get settingTabPlacementTitle => 'Posição das abas';

  @override
  String get settingTabPlacementDescription =>
      'Uma fileira de abas acima da aba aberta, ou uma coluna redimensionável à direita.';

  @override
  String get settingTabPlacementKeywords =>
      'posição, layout, disposição, lado, vertical, horizontal';

  @override
  String get tabPlacementTop => 'Em cima';

  @override
  String get tabPlacementRight => 'À direita';

  @override
  String get settingGridFontTitle => 'Fonte';

  @override
  String get settingGridFontDescription =>
      'Texto da grelha de dados. Por omissão JetBrains Mono, incluído na aplicação.';

  @override
  String get settingGridFontKeywords => 'grade, tabela, dados';

  @override
  String get settingGridFontSizeTitle => 'Tamanho da fonte';

  @override
  String settingGridFontSizeDescription(int min, int max) {
    return 'Texto na grade de dados, de $min a $max; o editor SQL usa um ponto a mais.';
  }

  @override
  String get settingRowHeightTitle => 'Altura das linhas';

  @override
  String get settingRowHeightDescription =>
      'A altura de uma linha da grade de dados, em pixels lógicos; nunca menor do que a fonte exige.';

  @override
  String get settingRowHeightKeywords =>
      'linha, espaçamento, densidade, compacto';

  @override
  String get settingPageSizeTitle => 'Tamanho da página';

  @override
  String get settingPageSizeDescription =>
      'Linhas que uma consulta busca antes de pausar; uma aba de tabela pode escolher o seu.';

  @override
  String get settingPageSizeKeywords =>
      'limite, buscar, paginação, páginas, resultados';

  @override
  String get pageSizeAll => 'Todas';

  @override
  String get settingEditorFontTitle => 'Fonte';

  @override
  String get settingEditorFontDescription =>
      'O editor SQL e o SQL noutros sítios: filtros, DDL, valores. Por omissão JetBrains Mono, incluído na aplicação.';

  @override
  String get settingEditorFontKeywords => 'console, código, monoespaçada';

  @override
  String get settingSoftWrapTitle => 'Quebrar linhas longas';

  @override
  String get settingSoftWrapDescription =>
      'Uma linha longa demais para o editor SQL continua abaixo; desativado, o editor rola na horizontal e sua barra de rolagem fica exata em scripts longos.';

  @override
  String get settingSoftWrapKeywords =>
      'quebra, quebra de linha, linhas longas';

  @override
  String get settingInlineHintsTitle => 'Mostrar nomes nas instruções';

  @override
  String get settingInlineHintsDescription =>
      'Mostra no editor SQL, antes de um valor, a coluna para onde ele vai e, antes de um literal, o parâmetro para o qual é passado.';

  @override
  String get settingInlineHintsKeywords =>
      'dicas, nomes de parâmetros, nomes de colunas, insert';

  @override
  String settingsNoMatch(String query) {
    return 'Nenhuma configuração corresponde a \"$query\"';
  }

  @override
  String get settingsSearchHint => 'Pesquisar configurações';

  @override
  String get clearSearchTooltip => 'Limpar (Esc)';

  @override
  String get fontSearchHint => 'Pesquisar fontes';

  @override
  String get fontListFailed => 'Não foi possível listar as fontes instaladas.';

  @override
  String get fontNoMatch => 'Nenhuma fonte corresponde.';

  @override
  String get tabSearchHint => 'Pesquisar abas';

  @override
  String get noTabsHint =>
      'Clique duas vezes em uma fonte de dados para abrir um console, ou em uma tabela para ver seus dados';

  @override
  String get settingsButtonTooltip => 'Configurações';

  @override
  String get hideSettingsCategoriesTooltip => 'Ocultar as categorias';

  @override
  String get showSettingsCategoriesTooltip => 'Mostrar as categorias';

  @override
  String get allTabsTooltip => 'Todas as abas';

  @override
  String get noMatchingTabs => 'Nenhuma aba corresponde';

  @override
  String get closeTabTooltip => 'Fechar';

  @override
  String get fileTypeAll => 'Todos os arquivos';

  @override
  String get fileTypeSqlite => 'Bancos de dados SQLite';

  @override
  String get fileTypeAccess => 'Bancos de dados do Microsoft Access';

  @override
  String get flatpakFolderNotAllowed =>
      'O SQLite precisa da pasta deste arquivo, e o Flatpak não permite que o Rosebase a abra. Permita a pasta em um terminal e inicie o Rosebase novamente: flatpak override --user --filesystem=<pasta> dev.rosebase.rosebase';

  @override
  String get cancel => 'Cancelar';

  @override
  String get close => 'Fechar';

  @override
  String get copy => 'Copiar';

  @override
  String get editorCut => 'Recortar';

  @override
  String get editorPaste => 'Colar';

  @override
  String get editorUndo => 'Desfazer';

  @override
  String get editorRedo => 'Refazer';

  @override
  String get save => 'Salvar';

  @override
  String get search => 'Pesquisar';

  @override
  String get renameDataSourceTitle => 'Renomear fonte de dados';

  @override
  String get rename => 'Renomear';

  @override
  String get addDataSourceTooltip => 'Adicionar uma fonte de dados';

  @override
  String addServerSource(String driver) {
    return '$driver…';
  }

  @override
  String addFileSource(String driver) {
    return 'Arquivo $driver…';
  }

  @override
  String get openSqliteFile => 'Abrir um arquivo de banco de dados…';

  @override
  String get treeSearchHint => 'Pesquisar no banco de dados';

  @override
  String get treeNoTables => 'Nenhuma tabela';

  @override
  String get treeTables => 'tabelas';

  @override
  String get treeViews => 'views';

  @override
  String get treeRoutines => 'rotinas';

  @override
  String get treeIndexes => 'índices';

  @override
  String get treeNotNull => 'not null';

  @override
  String get treeUniqueIndex => 'único';

  @override
  String get loading => 'Carregando…';

  @override
  String get chooseSchemasTooltip => 'Escolher os esquemas a mostrar';

  @override
  String get chooseDatabasesTooltip => 'Escolher os bancos de dados a mostrar';

  @override
  String shownOfAll(int shown, int all) {
    return '$shown de $all';
  }

  @override
  String get actionOpenConsole => 'Abrir console';

  @override
  String get actionRefresh => 'Atualizar';

  @override
  String get actionEdit => 'Editar…';

  @override
  String get actionRename => 'Renomear…';

  @override
  String get actionRemove => 'Remover';

  @override
  String get actionOpenData => 'Abrir dados';

  @override
  String get shownSchemas => 'Esquemas mostrados';

  @override
  String get allSchemas => 'Todos os esquemas';

  @override
  String get shownDatabases => 'Bancos de dados mostrados';

  @override
  String get allDatabases => 'Todos os bancos de dados';

  @override
  String fillIn(String fields) {
    return 'Preencha: $fields';
  }

  @override
  String connectedTo(String driver, String version) {
    return 'Conectado · $driver $version';
  }

  @override
  String keyringSaveFailed(String error) {
    return 'Não foi possível salvar a senha no chaveiro: $error';
  }

  @override
  String editSourceTitle(String driver) {
    return 'Editar fonte $driver';
  }

  @override
  String newSourceTitle(String driver) {
    return 'Nova fonte $driver';
  }

  @override
  String get fieldName => 'Nome';

  @override
  String get fieldHost => 'Host';

  @override
  String get fieldPort => 'Porta';

  @override
  String get fieldDatabase => 'Banco de dados';

  @override
  String get fieldUser => 'Usuário';

  @override
  String get fieldPassword => 'Senha';

  @override
  String get fieldDefaultSchema => 'Esquema padrão';

  @override
  String get fieldTls => 'TLS';

  @override
  String get noDatabaseHint => 'nenhum: nomeie as tabelas com o banco de dados';

  @override
  String get passwordUnchangedHint => 'inalterada';

  @override
  String get passwordInKeyring =>
      'A senha fica guardada no chaveiro do desktop.';

  @override
  String get testConnection => 'Testar conexão';

  @override
  String copiedTruncated(String size, int rows) {
    return 'Copiadas as primeiras $size células de $rows linhas: a seleção excede o limite de cópia';
  }

  @override
  String copiedCells(String size) {
    return 'Copiadas $size células';
  }

  @override
  String get connecting => 'Conectando…';

  @override
  String cannotOpen(String name, String error) {
    return 'Não foi possível abrir $name: $error';
  }

  @override
  String get running => 'Executando…';

  @override
  String get noResultSet =>
      'A consulta não retornou nenhum conjunto de resultados';

  @override
  String runQueryHint(String shortcut) {
    return 'Execute uma consulta com $shortcut';
  }

  @override
  String get noRows => 'Nenhuma linha';

  @override
  String get noRowsMatchFilter => 'Nenhuma linha corresponde ao filtro';

  @override
  String rowCount(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'linhas',
      one: 'linha',
    );
    return '$rows $_temp0';
  }

  @override
  String rowsAffected(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'linhas afetadas',
      one: 'linha afetada',
    );
    return '$rows $_temp0';
  }

  @override
  String milliseconds(int ms) {
    return '$ms ms';
  }

  @override
  String get valuePanelTooltip => 'Painel de valor (Shift+Enter)';

  @override
  String get viewOptionsTooltip => 'Opções de visualização';

  @override
  String get viewTranspose => 'Transpor';

  @override
  String errorPosition(int line, int column) {
    return 'linha $line, coluna $column';
  }

  @override
  String get error => 'Erro';

  @override
  String errorAt(String position) {
    return 'Erro em $position';
  }

  @override
  String cannotCount(String error) {
    return 'Não foi possível contar: $error';
  }

  @override
  String get fileTypeDelimited => 'Arquivos CSV e TSV';

  @override
  String cannotRead(String path, String reason) {
    return 'Não foi possível ler $path: $reason';
  }

  @override
  String get csvUnclosedQuote => 'um campo entre aspas não foi fechado';

  @override
  String get csvQuoteInUnquotedField => 'aspas dentro de um campo sem aspas';

  @override
  String get csvTextAfterQuotedField => 'texto depois de um campo entre aspas';

  @override
  String fileIsEmpty(String path) {
    return '$path está vazio';
  }

  @override
  String noSuchColumns(String table, String columns) {
    return 'Colunas inexistentes em $table: $columns';
  }

  @override
  String importFieldCountMismatch(int row, int fields, int header) {
    return 'A linha $row tem $fields campos, o cabeçalho $header';
  }

  @override
  String importedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linhas adicionadas: aplique-as para gravá-las',
      one: '1 linha adicionada: aplique-a para gravá-la',
    );
    return '$_temp0 na tabela';
  }

  @override
  String get submitBeforeSorting =>
      'Aplique ou reverta as alterações para ordenar as linhas';

  @override
  String get zeroRows => '0 linhas';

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
  String get changesNotWritten => 'As alterações não foram gravadas';

  @override
  String intervalMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String intervalSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get firstPage => 'Primeira página';

  @override
  String get previousPage => 'Página anterior';

  @override
  String get nextPage => 'Próxima página';

  @override
  String get lastPage => 'Última página';

  @override
  String get pageSize => 'Tamanho da página';

  @override
  String get countRows => 'Contar linhas';

  @override
  String get reloadTooltip => 'Recarregar';

  @override
  String get autoRefresh => 'Atualização automática';

  @override
  String autoRefreshEvery(String interval) {
    return 'Atualização automática a cada $interval';
  }

  @override
  String get autoRefreshOff => 'Desativada';

  @override
  String everyInterval(String interval) {
    return 'A cada $interval';
  }

  @override
  String get stopTooltip => 'Parar';

  @override
  String get addRowTooltip => 'Adicionar linha';

  @override
  String get deleteRowsTooltip => 'Excluir ou restaurar as linhas selecionadas';

  @override
  String get revertTooltip => 'Reverter as alterações';

  @override
  String get previewChangesTooltip => 'Visualizar as alterações';

  @override
  String get tablePanelChanges => 'Alterações';

  @override
  String queryConsoleTitle(String table) {
    return '$table: console';
  }

  @override
  String get toConsole => 'Para o console';

  @override
  String get toConsoleTooltip =>
      'Adiciona a consulta ao fim do console da tabela';

  @override
  String get submitTooltip => 'Aplicar';

  @override
  String get transactionAuto => 'Tx: Auto';

  @override
  String get transactionManual => 'Tx: Manual';

  @override
  String get commit => 'Commit';

  @override
  String get rollback => 'Rollback';

  @override
  String get importTooltip => 'Importar linhas de um arquivo CSV ou TSV';

  @override
  String get blockedDefinitionLoading => 'Lendo a definição da tabela…';

  @override
  String blockedDefinitionUnreadable(String error) {
    return 'Não foi possível ler a definição da tabela: $error';
  }

  @override
  String get blockedNoPrimaryKey =>
      'A tabela não tem chave primária nem colunas para encontrar uma linha, por isso a edição está desativada.';

  @override
  String get rowsFoundByValues =>
      'A tabela não tem chave primária: uma linha é encontrada por todos os seus valores. Uma alteração que atinge várias linhas idênticas é recusada.';

  @override
  String blockedKeyColumnsMissing(String columns) {
    return 'O resultado não contém a coluna-chave $columns.';
  }

  @override
  String rowCountMismatch(String statement, int changed) {
    return '$statement\nalterou $changed linhas em vez de uma, por isso nada foi gravado. A linha pode ter mudado desde que foi lida: recarregue e tente novamente.';
  }

  @override
  String get refusedNotConnected => 'Não conectado';

  @override
  String get refusedQueryRunning => 'Uma consulta está em execução';

  @override
  String get runStatementTooltip => 'Executar a instrução no cursor';

  @override
  String get runAllTooltip => 'Executar todas as instruções';

  @override
  String get historyTooltip => 'Histórico de consultas';

  @override
  String get historyEmpty =>
      'Nenhuma consulta executada nesta fonte de dados ainda';

  @override
  String get historyEmptyTab => 'Nenhuma consulta executada nesta aba ainda';

  @override
  String get nothingMatches => 'Nada corresponde';

  @override
  String get insert => 'Inserir';

  @override
  String get valueTitle => 'Valor';

  @override
  String get recordTitle => 'Registro';

  @override
  String get openInValueTab => 'Abrir na guia Valor';

  @override
  String get selectCell => 'Selecione uma célula';

  @override
  String valueSubtitle(String type, int row) {
    return '$type · linha $row';
  }

  @override
  String characterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count caracteres',
      one: '1 caractere',
    );
    return '$_temp0';
  }

  @override
  String showingFirst(int count) {
    return 'mostrando os primeiros $count';
  }

  @override
  String get formatJson => 'Formatar JSON';

  @override
  String get rawValue => 'Bruto';

  @override
  String cannotSave(String reason) {
    return 'Não foi possível salvar: $reason';
  }

  @override
  String overwriteTitle(String name) {
    return 'Substituir $name?';
  }

  @override
  String get overwriteWarning =>
      'O arquivo já existe. O conteúdo dele será perdido.';

  @override
  String get actionReplace => 'Substituir';

  @override
  String savedRows(int count, String path) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linhas salvas',
      one: '1 linha salva',
    );
    return '$_temp0 em $path';
  }

  @override
  String get export => 'Exportar';

  @override
  String get exportSqlInserts => 'Instruções SQL INSERT';

  @override
  String get pickerToggleTooltip => 'Mostrar ou ocultar o seletor (Alt+Down)';

  @override
  String get pickerNow => 'Agora';

  @override
  String get pickerToday => 'Hoje';

  @override
  String get pickerCloseTooltip => 'Fechar o seletor e digitar o valor (Esc)';

  @override
  String get previousMonth => 'Mês anterior';

  @override
  String get nextMonth => 'Próximo mês';

  @override
  String get previousYear => 'Ano anterior';

  @override
  String get nextYear => 'Próximo ano';

  @override
  String get earlierYears => 'Anos anteriores';

  @override
  String get laterYears => 'Anos seguintes';

  @override
  String get chooseMonth => 'Escolher um mês';

  @override
  String get chooseYear => 'Escolher um ano';

  @override
  String get settingsTabTitle => 'Configurações';

  @override
  String get keyringDismissed => 'o pedido do chaveiro foi fechado';

  @override
  String get defaultSchemaTag => 'padrão';

  @override
  String get monospaceTag => 'mono';

  @override
  String get settingsCategoryKeymap => 'Atalhos de teclado';

  @override
  String get keymapKeywords =>
      'atalho, atalho de teclado, tecla de atalho, combinação de teclas, teclado';

  @override
  String actionWithShortcut(String action, String shortcut) {
    return '$action ($shortcut)';
  }

  @override
  String get runQueryHintNoShortcut => 'Execute uma consulta com o botão ▶';

  @override
  String get noShortcut => 'Sem atalho';

  @override
  String get addShortcutTooltip => 'Adicionar um atalho';

  @override
  String removeShortcutTooltip(String shortcut) {
    return 'Remover $shortcut';
  }

  @override
  String get resetShortcutsTooltip => 'Restaurar os atalhos padrão';

  @override
  String get pressShortcut => 'Pressione um atalho…';

  @override
  String shortcutNeedsModifier(
    String shortcut,
    String control,
    String alt,
    String meta,
  ) {
    return '$shortcut precisa de $control, $alt ou $meta';
  }

  @override
  String shortcutTaken(String shortcut, String command) {
    return '$shortcut já está atribuído a “$command”.';
  }

  @override
  String get reassignShortcut => 'Reatribuir';

  @override
  String get findByShortcutTooltip => 'Encontrar uma ação pelo atalho';

  @override
  String shortcutNotBound(String shortcut) {
    return 'Nenhuma ação usa $shortcut';
  }

  @override
  String get commandOpenFileTitle => 'Abrir arquivo';

  @override
  String get commandOpenFileDescription =>
      'Pede um arquivo de banco de dados para adicionar como fonte de dados, ou um arquivo SQL para editar em um console.';

  @override
  String get commandGlobalSearchTitle => 'Pesquisar em tudo';

  @override
  String get commandGlobalSearchDescription =>
      'Encontra fontes de dados, as tabelas e colunas já lidas, as abas abertas e as configurações.';

  @override
  String get commandNewConsoleTitle => 'Novo console';

  @override
  String get commandNewConsoleDescription =>
      'Abre um console na fonte de dados da aba atual.';

  @override
  String get commandSaveFileTitle => 'Salvar';

  @override
  String get commandSaveFileDescription =>
      'Salva o texto do console no seu arquivo SQL, ou pergunta onde salvá-lo.';

  @override
  String get commandSaveFileAsTitle => 'Salvar como';

  @override
  String get commandSaveFileAsDescription =>
      'Salva o texto do console em um novo arquivo SQL, que o console edita a partir de então.';

  @override
  String get fileTypeSql => 'Arquivos SQL';

  @override
  String get unsavedChanges => 'Alterações não salvas';

  @override
  String get closeUnsavedTitle => 'Fechar sem salvar?';

  @override
  String get closeUnsavedWarning =>
      'As alterações não salvas destes arquivos serão perdidas:';

  @override
  String get sqlFileNeedsSource =>
      'Adicione primeiro uma fonte de dados: um arquivo SQL abre em um console nela.';

  @override
  String get dropFilesHint =>
      'Solte um arquivo SQL ou de banco de dados para abri-lo';

  @override
  String get commandCloseTabTitle => 'Fechar aba';

  @override
  String get commandCloseTabDescription => 'Fecha a aba atual.';

  @override
  String get commandNextTabTitle => 'Próxima aba';

  @override
  String get commandNextTabDescription => 'Vai para a próxima aba.';

  @override
  String get commandPreviousTabTitle => 'Aba anterior';

  @override
  String get commandPreviousTabDescription => 'Vai para a aba anterior.';

  @override
  String get commandRunQueryTitle => 'Executar';

  @override
  String get commandRunQueryDescription =>
      'Executa a instrução no cursor. Numa aba de tabela, aplica as alterações pendentes ou recarrega as linhas.';

  @override
  String get commandRunScriptTitle => 'Executar tudo';

  @override
  String get commandRunScriptDescription =>
      'Executa todas as instruções do console.';

  @override
  String get commandStopQueryTitle => 'Parar';

  @override
  String get commandStopQueryDescription => 'Para a consulta em execução.';

  @override
  String get commandOpenHistoryTitle => 'Histórico de consultas';

  @override
  String get commandOpenHistoryDescription =>
      'Mostra as consultas executadas no console.';

  @override
  String get commandRefreshSchemaTitle => 'Atualizar a árvore do banco';

  @override
  String get commandRefreshSchemaDescription =>
      'Recarrega a árvore da fonte de dados da aba atual.';

  @override
  String get commandToggleSoftWrapTitle => 'Alternar a quebra de linha';

  @override
  String get commandToggleSoftWrapDescription =>
      'Quebra as linhas longas do editor SQL ou o faz rolar na horizontal.';

  @override
  String get commandFormatSqlTitle => 'Formatar SQL';

  @override
  String get commandFormatSqlDescription =>
      'Organiza a seleção, ou todo o texto do console, para leitura: cláusulas em linhas próprias, listas com um item por linha.';

  @override
  String get commandCompactSqlTitle => 'Compactar SQL';

  @override
  String get commandCompactSqlDescription =>
      'Coloca cada instrução da seleção, ou de todo o texto do console, em uma linha.';

  @override
  String get commandExplainPlanTitle => 'Plano de execução';

  @override
  String get commandExplainPlanDescription =>
      'Mostra como o banco de dados executaria a seleção ou a instrução no cursor.';

  @override
  String get consoleNoDatabaseWarning =>
      'Nomes de tabela sem esquema não serão resolvidos';

  @override
  String get runThisStatement => 'Executar esta instrução';

  @override
  String editorLineColumn(int line, int column) {
    return 'Lin $line, col $column';
  }

  @override
  String editorStatementOf(int index, int count, String kind) {
    return 'Instrução $index de $count · $kind';
  }

  @override
  String get commandOpenSettingsTitle => 'Configurações';

  @override
  String get commandOpenSettingsDescription => 'Abre as configurações.';

  @override
  String get commandNextBlockTitle => 'Próximo bloco';

  @override
  String get commandNextBlockDescription =>
      'Passa o teclado para a próxima parte da janela: a árvore de bancos de dados, as abas, a barra de ferramentas, o editor, a grade.';

  @override
  String get commandPreviousBlockTitle => 'Bloco anterior';

  @override
  String get commandPreviousBlockDescription =>
      'Passa o teclado para a parte anterior da janela.';

  @override
  String get commandGoToExplorerTitle => 'Ir para a árvore de bancos de dados';

  @override
  String get commandGoToExplorerDescription =>
      'Passa o teclado para a árvore de bancos de dados, mostrando-a se estiver oculta.';

  @override
  String get commandGoToTabsTitle => 'Ir para as abas';

  @override
  String get commandGoToTabsDescription =>
      'Passa o teclado para a lista de abas: as setas trocam de aba, digitar as pesquisa e Enter entra na aba.';

  @override
  String get commandGoToToolbarTitle => 'Ir para a barra de ferramentas';

  @override
  String get commandGoToToolbarDescription =>
      'Passa o teclado para o primeiro botão acima do conteúdo da aba; Tab avança pelos botões.';

  @override
  String get commandGoToEditorTitle => 'Ir para o editor';

  @override
  String get commandGoToEditorDescription =>
      'Passa o teclado para o editor SQL do console, ou para o filtro de uma tabela.';

  @override
  String get commandGoToGridTitle => 'Ir para a grade';

  @override
  String get commandGoToGridDescription =>
      'Passa o teclado para a grade de linhas.';

  @override
  String get commandZoomInTitle => 'Aumentar zoom';

  @override
  String get commandZoomInDescription => 'Aumenta toda a interface.';

  @override
  String get commandZoomOutTitle => 'Diminuir zoom';

  @override
  String get commandZoomOutDescription => 'Diminui toda a interface.';

  @override
  String get commandZoomResetTitle => 'Redefinir zoom';

  @override
  String get commandZoomResetDescription => 'Mostra a interface em 100%.';

  @override
  String get commandShowContextMenuTitle => 'Abrir menu de contexto';

  @override
  String get commandShowContextMenuDescription =>
      'Abre o menu do item selecionado, como um clique com o botão direito nele.';

  @override
  String get commandAddRowTitle => 'Adicionar linha';

  @override
  String get commandAddRowDescription =>
      'Adiciona uma linha à tabela em edição.';

  @override
  String get commandDeleteRowsTitle => 'Excluir linhas';

  @override
  String get commandDeleteRowsDescription =>
      'Marca as linhas selecionadas para exclusão, ou as restaura.';

  @override
  String get commandSetNullTitle => 'Definir NULL';

  @override
  String get commandSetNullDescription =>
      'Define as células selecionadas como NULL.';

  @override
  String get commandRevertChangesTitle => 'Reverter alterações';

  @override
  String get commandRevertChangesDescription =>
      'Descarta as alterações pendentes da tabela.';

  @override
  String get commandSelectAllCellsTitle => 'Selecionar todas as células';

  @override
  String get commandSelectAllCellsDescription =>
      'Seleciona todas as linhas e colunas da grade.';

  @override
  String get commandCopyCellsTitle => 'Copiar células';

  @override
  String get commandCopyCellsDescription =>
      'Copia as células selecionadas, separadas por tabulações.';

  @override
  String get commandEditCellTitle => 'Editar célula';

  @override
  String get commandEditCellDescription => 'Abre o editor na célula em foco.';

  @override
  String get cellMenuCopyAs => 'Copiar como';

  @override
  String get cellMenuFilter => 'Filtrar pelo valor';

  @override
  String get cellMenuRevertValues => 'Reverter valores';

  @override
  String get cellMenuShowValue => 'Mostrar valor';

  @override
  String cellMenuDuplicateRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Duplicar $count linhas',
      one: 'Duplicar linha',
    );
    return '$_temp0';
  }

  @override
  String cellMenuDeleteRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Excluir $count linhas',
      one: 'Excluir linha',
    );
    return '$_temp0';
  }

  @override
  String cellMenuRestoreRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Restaurar $count linhas',
      one: 'Restaurar linha',
    );
    return '$_temp0';
  }

  @override
  String get columnListTooltip => 'Ir para a coluna';

  @override
  String get columnListSearchHint => 'Pesquisar colunas';

  @override
  String get columnListPrimaryKey => 'chave primária';

  @override
  String get globalSearchHint =>
      'Fontes de dados, tabelas, colunas, abas, configurações';

  @override
  String get globalSearchPrompt =>
      'Digite para pesquisar. Tab muda a categoria.';

  @override
  String get nothingFound => 'Nada encontrado';

  @override
  String globalSearchNotSearched(String sources) {
    return 'Não pesquisados: $sources. Suas tabelas e colunas são encontradas depois que os esquemas são lidos, por exemplo ao abri-los na árvore de bancos de dados.';
  }

  @override
  String get searchCategoryAll => 'Tudo';

  @override
  String get searchCategoryDataSources => 'Fontes de dados';

  @override
  String get searchCategoryTables => 'Tabelas';

  @override
  String get searchCategoryColumns => 'Colunas';

  @override
  String get searchCategoryTabs => 'Abas abertas';

  @override
  String get searchCategorySettings => 'Configurações';

  @override
  String get consoleOutputTab => 'Saída do banco de dados';

  @override
  String get consoleHistoryTab => 'Histórico';

  @override
  String get historyRunAgain => 'Executar novamente';

  @override
  String get consoleMessagesTab => 'Mensagens';

  @override
  String get consoleOutputTitle => 'Saída';

  @override
  String get consoleMaximizeOutput => 'Maximizar a saída';

  @override
  String get consoleRestoreOutput => 'Restaurar a saída';

  @override
  String consoleSummary(int count, int ms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instruções',
      one: '1 instrução',
    );
    return '$_temp0 · $ms ms';
  }

  @override
  String consoleSummaryErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erros',
      one: '1 erro',
    );
    return '$_temp0';
  }

  @override
  String consoleRowsMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'linhas',
      one: 'linha',
    );
    return '$rows $_temp0';
  }

  @override
  String consoleRowsCutMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'linhas',
      one: 'linha',
    );
    return 'primeiras $rows $_temp0';
  }

  @override
  String get consoleErrorMeta => 'erro';

  @override
  String consoleRowsChanged(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'linhas alteradas',
      one: 'linha alterada',
    );
    return '$rows $_temp0';
  }

  @override
  String get consoleErrorTitle => 'Erro';

  @override
  String consoleErrorCodeTitle(String code) {
    return 'Erro $code';
  }

  @override
  String consoleErrorWhere(int index, int line) {
    return 'Instrução $index, linha $line.';
  }

  @override
  String get consoleErrorBefore => 'As instruções anteriores foram executadas.';

  @override
  String consoleGoToLine(int line) {
    return 'Ir para a linha $line';
  }

  @override
  String get consoleCopyError => 'Copiar o erro';

  @override
  String get consoleNoMessages => 'Ainda não há mensagens';

  @override
  String get consoleHintRun => 'executar a instrução no cursor';

  @override
  String get consoleHintRunAll => 'executar o script inteiro';

  @override
  String get consoleHintExplain => 'mostrar seu plano';

  @override
  String get consoleHintGutterRuns => 'na margem executa uma instrução';

  @override
  String get commandToggleOutputTitle => 'Mostrar ou ocultar a saída';

  @override
  String get commandToggleOutputDescription =>
      'Oculta a saída sob o editor de um console ou a mostra de novo.';

  @override
  String get consoleCutNote =>
      'Outras instruções foram executadas depois, então só a primeira página de linhas foi lida: execute-a sozinha para obter o resto.';

  @override
  String get consoleHideResults => 'Ocultar os resultados';

  @override
  String get consoleShowResults => 'Mostrar os resultados';

  @override
  String get historyScopeTab => 'Esta aba';

  @override
  String get historyScopeDataSource => 'Toda a fonte de dados';

  @override
  String get historyScopeTooltip => 'Quais consultas mostrar';

  @override
  String get columnMenuCopyName => 'Copiar nome da coluna';

  @override
  String get columnMenuPin => 'Fixar coluna';

  @override
  String get columnMenuUnpin => 'Desafixar coluna';

  @override
  String get columnMenuPinUpTo => 'Fixar colunas até aqui';

  @override
  String get columnMenuUnpinAll => 'Desafixar todas as colunas';

  @override
  String get columnMenuHide => 'Ocultar coluna';

  @override
  String get columnMenuHideOthers => 'Ocultar outras colunas';

  @override
  String get columnMenuShowAll => 'Mostrar todas as colunas';

  @override
  String get columnMenuFitToWindow => 'Ajustar colunas à janela';

  @override
  String get columnMenuResetWidths => 'Redefinir largura das colunas';

  @override
  String get columnMenuSortAscending => 'ORDER BY crescente';

  @override
  String get columnMenuSortDescending => 'ORDER BY decrescente';

  @override
  String get tabMenuClose => 'Fechar';

  @override
  String get tabMenuCloseOthers => 'Fechar outras abas';

  @override
  String get tabMenuCloseAll => 'Fechar todas as abas';

  @override
  String get tabMenuCloseBelow => 'Fechar abas abaixo';

  @override
  String get tabMenuCloseRight => 'Fechar abas à direita';

  @override
  String get tabMenuCopyReference => 'Copiar referência';

  @override
  String get tabMenuPin => 'Fixar aba';

  @override
  String get tabMenuUnpin => 'Desafixar aba';

  @override
  String get tabMenuReopenClosed => 'Reabrir aba fechada';

  @override
  String get tabMenuExport => 'Exportar dados para arquivo';

  @override
  String get unpinTabTooltip => 'Desafixar';

  @override
  String get commandReopenClosedTabTitle => 'Reabrir aba fechada';

  @override
  String get commandReopenClosedTabDescription =>
      'Reabre a última aba fechada.';

  @override
  String get tabMenuUnpinAll => 'Desafixar todas as abas';

  @override
  String get actionModifyTable => 'Modificar tabela…';

  @override
  String get actionModifyColumn => 'Modificar coluna…';

  @override
  String get actionModifyIndex => 'Modificar índice…';

  @override
  String get actionNew => 'Novo';

  @override
  String get actionDrop => 'Eliminar…';

  @override
  String get actionCopyName => 'Copiar nome';

  @override
  String get copyQualifiedName => 'Nome qualificado';

  @override
  String get actionTruncate => 'Esvaziar…';

  @override
  String dropTableTitle(String name) {
    return 'Eliminar a tabela $name?';
  }

  @override
  String dropViewTitle(String name) {
    return 'Eliminar a vista $name?';
  }

  @override
  String truncateTitle(String name) {
    return 'Eliminar todas as linhas de $name?';
  }

  @override
  String get dropTableWarning =>
      'A tabela é eliminada com todas as linhas e os seus separadores são fechados. Não é possível anular.';

  @override
  String get dropViewWarning =>
      'A vista é eliminada e os seus separadores são fechados. Não é possível anular.';

  @override
  String get truncateWarning =>
      'A tabela mantém-se, todas as suas linhas são eliminadas. Não é possível anular.';

  @override
  String get dropCascade =>
      'CASCADE: eliminar também tudo o que depende dela, como vistas e chaves estrangeiras';

  @override
  String get truncateCascade =>
      'CASCADE: eliminar também todas as linhas das tabelas que a referenciam';

  @override
  String get dropConfirm => 'Eliminar';

  @override
  String get truncateConfirm => 'Esvaziar';

  @override
  String removeSourceTitle(String name) {
    return 'Remover $name?';
  }

  @override
  String get removeSourceWarning =>
      'A fonte de dados é removida da lista com as definições de ligação e a palavra-passe guardada. A base de dados não é alterada.';

  @override
  String get consoleSourceTooltip =>
      'Fonte de dados em que as consultas são executadas';

  @override
  String get consoleWhereTooltip => 'Onde as consultas são executadas';

  @override
  String get consoleDatabaseTooltip =>
      'Base de dados onde as consultas são executadas; USE numa consulta altera-a';

  @override
  String get consoleSchemaTooltip =>
      'Esquema onde as consultas são executadas; SET search_path numa consulta altera-o';

  @override
  String get consoleNoDatabase => 'Sem base de dados';

  @override
  String structureTabTitle(String name) {
    return 'Modificar $name';
  }

  @override
  String get structureFolderColumns => 'colunas';

  @override
  String get structureFolderKeys => 'chaves';

  @override
  String get structureFolderForeignKeys => 'chaves estrangeiras';

  @override
  String get structureFolderIndexes => 'índices';

  @override
  String get structureFolderChecks => 'checks';

  @override
  String get structureFolderTriggers => 'triggers';

  @override
  String get structureKindColumn => 'Coluna';

  @override
  String get structureKindKey => 'Chave';

  @override
  String get structureKindForeignKey => 'Chave estrangeira';

  @override
  String get structureKindIndex => 'Índice';

  @override
  String get structureKindCheck => 'Check';

  @override
  String get structureKindTrigger => 'Trigger';

  @override
  String get structureAdd => 'Adicionar';

  @override
  String get structureRemove => 'Remover';

  @override
  String get structureDuplicate => 'Duplicar';

  @override
  String get structureMoveUp => 'Mover para cima';

  @override
  String get structureMoveDown => 'Mover para baixo';

  @override
  String get structureUnnamed => 'sem nome';

  @override
  String get structureAutoIncrementTag => 'autoincremento';

  @override
  String get structureName => 'Nome';

  @override
  String get structureComment => 'Comentário';

  @override
  String get structureEngine => 'Engine';

  @override
  String get structureCollation => 'Collation';

  @override
  String get structureNextAutoIncrement => 'Próximo autoincremento';

  @override
  String get structureOptions => 'Opções';

  @override
  String get structureDataType => 'Tipo de dados';

  @override
  String get structureNotNull => 'Not null';

  @override
  String get structureAutoIncrement => 'Autoincremento';

  @override
  String get structureColumnKind => 'Tipo de coluna';

  @override
  String get structureColumnKindNormal => 'Normal';

  @override
  String get structureColumnKindVirtual => 'Gerada, virtual';

  @override
  String get structureColumnKindStored => 'Gerada, armazenada';

  @override
  String get structureDefault => 'Expressão padrão';

  @override
  String get structureExpression => 'Expressão';

  @override
  String get structureHidden => 'Oculta';

  @override
  String get structureOnUpdate => 'Ao atualizar';

  @override
  String get structureColumns => 'Colunas';

  @override
  String get structurePrimaryKey => 'Chave primária';

  @override
  String get structureUnique => 'Único';

  @override
  String get structureTargetTable => 'Tabela de destino';

  @override
  String get structureTargetColumns => 'Colunas de destino';

  @override
  String get structureOnDelete => 'Ao excluir';

  @override
  String get structureCondition => 'Condição';

  @override
  String get structureTiming => 'Momento';

  @override
  String get structureEvents => 'Eventos';

  @override
  String get structureForEachRow => 'Para cada linha';

  @override
  String get structureBody => 'Corpo';

  @override
  String get structureAddColumnTo => 'Adicionar uma coluna';

  @override
  String structureRemoveColumnFrom(String column) {
    return 'Remover $column';
  }

  @override
  String get structurePreview => 'Visualização';

  @override
  String get structureNoChanges => 'Sem alterações';

  @override
  String get structureExecute => 'Executar';

  @override
  String get structureOpenInConsole => 'Abrir no console';

  @override
  String get structureReset => 'Redefinir';

  @override
  String structureConnectFailed(String error) {
    return 'Não foi possível conectar: $error';
  }

  @override
  String get hintRequired => 'obrigatório';

  @override
  String get hintNone => 'nenhum';

  @override
  String get hintDatabaseDefault => 'padrão do banco de dados';

  @override
  String get hintNamedByDatabase => 'nome dado pelo banco de dados';

  @override
  String get hintNoDefault => 'sem valor padrão';

  @override
  String get hintNoPassword => 'sem senha';

  @override
  String get hintEmptyString => 'string vazia';

  @override
  String get structureSearchHint => 'Pesquisar na estrutura';

  @override
  String gridSemanticsLabel(int rows, int columns) {
    return 'Linhas: $rows, colunas: $columns';
  }

  @override
  String gridCellSemantics(int row, String column, String value) {
    return 'Linha $row, $column: $value';
  }

  @override
  String get settingsCategoryPrivacy => 'Privacidade';

  @override
  String get settingPrivacyPolicyTitle => 'Política de privacidade';

  @override
  String get settingPrivacyPolicyDescription =>
      'O que o Rosebase guarda neste computador e o que envia pela rede. A política está em inglês.';

  @override
  String get settingPrivacyPolicyKeywords =>
      'privacidade, política, dados, dados pessoais, telemetria, rastreamento, estatísticas, registos, logs, senhas, rede, LGPD, RGPD';

  @override
  String get readPrivacyPolicy => 'Ler';

  @override
  String get privacyPolicyUnreadable =>
      'Não foi possível ler a política dos ficheiros da aplicação.';

  @override
  String cannotOpenLink(String url) {
    return 'O ambiente de trabalho não conseguiu abrir $url.';
  }

  @override
  String get settingsCategoryAbout => 'Sobre';

  @override
  String get settingVersionTitle => 'Versão';

  @override
  String get settingVersionDescription =>
      'A versão do Rosebase em execução. Copie-a com a do sistema para relatar um problema.';

  @override
  String get settingVersionKeywords => 'versão, build, lançamento, sobre';

  @override
  String updateButton(String version) {
    return 'Atualizar para $version';
  }

  @override
  String updateRunningVersion(String version) {
    return 'Você tem a versão $version.';
  }

  @override
  String get updateDownload => 'Baixar';

  @override
  String get updateReleasePage => 'Página da versão';

  @override
  String get updateHowToAppImage =>
      'Baixe a nova AppImage e inicie-a no lugar desta.';

  @override
  String updateHowToDeb(String file) {
    return 'Baixe o pacote e instale-o por cima deste: `sudo apt install ./$file`';
  }

  @override
  String updateHowToFlatpak(String file) {
    return 'Baixe o pacote e instale-o por cima deste: `flatpak install ./$file`';
  }

  @override
  String get updateHowToNix =>
      'O Rosebase vem de um flake do Nix: atualize a entrada dele (`nix flake update`) e recompile.';

  @override
  String get updateHowToArchive =>
      'Baixe o arquivo compactado e descompacte-o no lugar deste.';

  @override
  String get updateHowToMac =>
      'Baixe a imagem de disco e arraste o Rosebase para Aplicativos, substituindo este.';

  @override
  String get updateHowToWindows =>
      'Baixe o instalador e execute-o: ele substitui esta versão.';

  @override
  String get settingUpdatesTitle => 'Atualizações';

  @override
  String get settingUpdatesDescription =>
      'O Rosebase pergunta ao GitHub por novas versões ao iniciar e uma vez por dia, e mostra uma mais recente no cabeçalho. Uma alfa ou beta só é oferecida a quem usa uma.';

  @override
  String get settingUpdatesKeywords =>
      'atualização, nova versão, versão, verificar, baixar';

  @override
  String get updateUpToDate => 'Esta é a versão mais recente.';

  @override
  String get updateCheckFailed =>
      'Não foi possível acessar o GitHub para procurar atualizações.';

  @override
  String get updateChecking => 'Procurando atualizações…';

  @override
  String get checkForUpdatesNow => 'Verificar agora';

  @override
  String get settingsCategoryBackup => 'Backup';

  @override
  String get settingSettingsFileTitle => 'Arquivo de configurações';

  @override
  String get settingSettingsFileDescription =>
      'Salva as configurações e os atalhos de teclado em um arquivo, ou os obtém de um, como um salvo em outro computador. Fontes de dados, senhas, histórico de consultas e abas abertas não fazem parte dele.';

  @override
  String get settingSettingsFileKeywords =>
      'exportar, importar, transferir, mover, copiar, backup, arquivo, atalhos';

  @override
  String get settingsExport => 'Exportar…';

  @override
  String get settingsImport => 'Importar…';

  @override
  String get settingsRestore => 'Desfazer a importação';

  @override
  String get settingsRestored =>
      'As configurações de antes da importação voltaram.';

  @override
  String get settingsFileType => 'Configurações do Rosebase';

  @override
  String settingsExported(String path) {
    return 'Configurações salvas em $path';
  }

  @override
  String get settingsNotSettingsFile =>
      'não é um arquivo de configurações do Rosebase';

  @override
  String settingsOtherApp(String app) {
    return 'contém as configurações de $app';
  }

  @override
  String settingsNewer(String version) {
    return 'foi salvo pelo Rosebase $version, mais recente que este: atualize o Rosebase para importá-lo';
  }

  @override
  String get settingsSame =>
      'O arquivo contém as configurações que você já tem.';

  @override
  String get settingsImportTitle => 'Importar configurações?';

  @override
  String get settingsImportWarning =>
      'As configurações atuais ficam guardadas até a próxima importação: «Desfazer a importação» as traz de volta.';

  @override
  String get settingsImportConfirm => 'Importar';

  @override
  String get settingsImportChanges => 'Estas configurações mudam:';

  @override
  String get settingsImported => 'Configurações importadas.';

  @override
  String get settingGistTitle => 'GitHub Gist';

  @override
  String get settingGistDescription =>
      'Salva o arquivo de configurações em um gist secreto da sua conta do GitHub e o restaura de lá, por exemplo em outro computador. Um gist secreto não aparece em listas nem buscas, mas qualquer pessoa com o link pode lê-lo; ele não contém fontes de dados nem senhas.';

  @override
  String get settingGistKeywords =>
      'github, gist, backup, nuvem, sincronizar, restaurar, entrar';

  @override
  String get gistSignIn => 'Entrar no GitHub…';

  @override
  String gistSignedIn(String login) {
    return 'Conectado ao GitHub como $login';
  }

  @override
  String get gistSave => 'Salvar no gist';

  @override
  String get gistRestore => 'Restaurar do gist…';

  @override
  String get gistSignOut => 'Sair';

  @override
  String get gistSaved => 'Configurações salvas no seu gist secreto.';

  @override
  String get gistEmpty =>
      'Esta conta do GitHub ainda não tem um gist de configurações: salve nele primeiro.';

  @override
  String gistNotRead(String reason) {
    return 'Não é possível ler o gist: $reason';
  }

  @override
  String get gistFailed =>
      'Não foi possível conectar ao GitHub. Tente mais tarde.';

  @override
  String get gistSignInAgain =>
      'O GitHub não aceita mais este login: entre novamente.';

  @override
  String get gistSignedOut =>
      'Você saiu do GitHub. O gist continua na sua conta.';

  @override
  String get gitHubSignInTitle => 'Entrar no GitHub';

  @override
  String get gitHubSignInSteps =>
      'Abra o GitHub e digite este código lá. O Rosebase pede apenas para ler e gravar seus gists.';

  @override
  String get gitHubCopyCode => 'Copiar código';

  @override
  String get gitHubOpen => 'Abrir o GitHub';

  @override
  String get gitHubConnecting => 'Pedindo um código ao GitHub…';

  @override
  String get gitHubWaiting => 'Aguardando o código ser digitado no GitHub…';

  @override
  String get gitHubDenied => 'O login foi recusado no GitHub.';

  @override
  String get gitHubExpired =>
      'O código expirou antes de ser digitado: cancele e entre novamente.';

  @override
  String get updateInstall => 'Instalar e reiniciar';

  @override
  String get updateHowToSelf =>
      'O Rosebase baixa a nova versão, verifica que é a da versão publicada, coloca-a no lugar desta e reinicia.';

  @override
  String get updateDownloading => 'Baixando a nova versão…';

  @override
  String get updateRestarting => 'Reiniciando…';

  @override
  String get updateHowToDownloadSelf =>
      'O Rosebase transfere a nova versão para a sua pasta de transferências, verifica que é a da versão publicada e indica o comando que a instala.';

  @override
  String get updateDownloaded =>
      'A nova versão foi transferida e verificada. Instale-a com este comando num terminal e depois reinicie o Rosebase:';

  @override
  String get updateCommandCopied => 'Copiado';

  @override
  String get updateDownloadInBrowser => 'Transferir no navegador';

  @override
  String get updateFailedUnsaved =>
      'O Rosebase não consegue guardar a nova versão na sua pasta de transferências. Transfira-a no navegador.';

  @override
  String get updateFailedNetwork =>
      'Não foi possível baixar a nova versão. Tente novamente ou baixe-a você mesmo.';

  @override
  String get updateFailedRejected =>
      'O download não corresponde à assinatura da versão, por isso não foi instalado. Baixe a nova versão na página da versão.';

  @override
  String get updateFailedUnwritable =>
      'O Rosebase não consegue gravar na pasta em que está instalado. Baixe a nova versão você mesmo.';

  @override
  String get updateFailedInstall =>
      'Não foi possível instalar a nova versão. Baixe-a você mesmo.';

  @override
  String get updateFailedRestart =>
      'A nova versão está instalada: inicie o Rosebase de novo para usá-la.';

  @override
  String versionWithBuild(String version, String build) {
    return '$version, build $build';
  }

  @override
  String get copyVersionTooltip => 'Copiar a versão e o sistema';

  @override
  String get versionCopied => 'Versão e sistema copiados';

  @override
  String get settingChangelogTitle => 'Registo de alterações';

  @override
  String get settingChangelogDescription =>
      'O que mudou em cada versão, no GitHub.';

  @override
  String get settingChangelogKeywords =>
      'registo de alterações, alterações, notas de versão, novidades, histórico, changelog';

  @override
  String get settingIssuesTitle => 'Issues';

  @override
  String get settingIssuesDescription =>
      'Relate um problema ou sugira uma funcionalidade no GitHub.';

  @override
  String get settingIssuesKeywords =>
      'issues, erro, bug, problema, relatar, feedback, pedido de funcionalidade, suporte';

  @override
  String get settingLicencesTitle => 'Licenças';

  @override
  String get settingLicencesDescription =>
      'O Rosebase é de código aberto sob a licença MIT e é feito com pacotes de código aberto, cada um com a sua própria licença.';

  @override
  String get settingLicencesKeywords =>
      'licença, código aberto, MIT, direitos de autor, legal, terceiros';

  @override
  String get showLicences => 'Mostrar';

  @override
  String get openLinkButton => 'Abrir';

  @override
  String get settingReportProblemTitle => 'Relatar um problema';

  @override
  String get settingReportProblemDescription =>
      'Abre um relatório de erro no GitHub com a versão e o sistema preenchidos. O registo só é incluído se o adicionar depois de o ver.';

  @override
  String get settingReportProblemKeywords =>
      'relatar, problema, erro, bug, falha, registo, log, feedback, issue';

  @override
  String get reportProblemButton => 'Relatar…';

  @override
  String get reportProblemIntro =>
      'Abre o formulário de relatório de erros no GitHub com o que está abaixo. O navegador envia-o ao GitHub ao abrir a página; o relatório só é publicado quando o submeter lá, e as issues são públicas.';

  @override
  String get reportVersionLabel => 'Versão';

  @override
  String get reportSystemLabel => 'Sistema';

  @override
  String get reportAddLog => 'Adicionar o registo como mostrado';

  @override
  String reportLogFits(int shown, int total) {
    return 'As últimas $shown das $total linhas do registo cabem no relatório. Para enviar tudo, anexe os ficheiros da pasta do registo.';
  }

  @override
  String get openLogFolder => 'Abrir a pasta do registo';

  @override
  String get openOnGitHub => 'Abrir no GitHub';

  @override
  String get logUnreadable => 'Não foi possível ler o registo.';

  @override
  String get logEmpty => 'O registo está vazio.';

  @override
  String get sshTunnel => 'Conectar por um túnel SSH';

  @override
  String get sshTunnelHint =>
      'O host e a porta acima são os que o servidor SSH vê.';

  @override
  String get fieldSshHost => 'Host SSH';

  @override
  String get fieldSshPort => 'Porta SSH';

  @override
  String get fieldSshUser => 'Usuário SSH';

  @override
  String get fieldSshAuth => 'Entrar com';

  @override
  String get sshAuthPassword => 'Senha';

  @override
  String get sshAuthKey => 'Arquivo de chave';

  @override
  String get sshAuthAgent => 'Agente SSH';

  @override
  String get fieldKeyFile => 'Arquivo de chave';

  @override
  String get chooseKeyFile => 'Escolher um arquivo de chave';

  @override
  String get fieldSshPassword => 'Senha SSH';

  @override
  String get fieldPassphrase => 'Frase secreta da chave';

  @override
  String get hintNoPassphrase => 'sem frase secreta';

  @override
  String get sshAgentNote => 'Entra com as chaves do agente SSH em execução.';

  @override
  String get secretsInKeyring =>
      'As senhas e a frase secreta da chave ficam no chaveiro da área de trabalho.';

  @override
  String get sshVerifyFullUnsupported =>
      'verify-full não consegue verificar o certificado por um túnel SSH: escolha require.';

  @override
  String trustedHostKey(String key) {
    return 'Chave de host confiável: $key';
  }

  @override
  String get forgetHostKey => 'Esquecer';

  @override
  String hostKeyTitle(String server) {
    return 'Confiar no servidor SSH $server?';
  }

  @override
  String get hostKeyWarning =>
      'A chave de host ainda não é conhecida. Compare a impressão digital abaixo com a que o administrador do servidor lhe der: se forem diferentes, alguém pode estar entre você e o servidor.';

  @override
  String get hostKeyTrust => 'Confiar e conectar';

  @override
  String connectionLostNotice(String reason) {
    return 'A conexão foi perdida ($reason). A próxima consulta conecta de novo; o que a sessão tinha, como uma transação aberta ou o esquema escolhido, se perdeu.';
  }

  @override
  String lostBeforeCommit(String reason) {
    return 'A conexão foi perdida antes de as alterações serem confirmadas ($reason), então o servidor as reverteu: nada foi gravado. As alterações continuam aqui; Aplicar conecta de novo.';
  }

  @override
  String lostDuringCommit(String reason) {
    return 'A conexão foi perdida enquanto as alterações eram confirmadas ($reason): elas podem ou não ter sido gravadas. Recarregue as linhas para ver antes de aplicar de novo, o que poderia gravá-las duas vezes.';
  }

  @override
  String lostTransaction(String reason) {
    return 'A conexão foi perdida ($reason) e o servidor reverteu a transação aberta: as alterações enviadas nela não estão no banco. As alterações ainda exibidas também não foram gravadas; Aplicar conecta de novo e inicia uma nova transação.';
  }

  @override
  String get changesMayBeWritten => 'As alterações podem ter sido gravadas';

  @override
  String get transactionRolledBack => 'Transação revertida';

  @override
  String structureLostUnchanged(String reason) {
    return 'A conexão foi perdida antes de as alterações serem confirmadas ($reason): a tabela não mudou. Executar conecta de novo.';
  }

  @override
  String structureLostCommit(String reason) {
    return 'A conexão foi perdida enquanto as alterações eram confirmadas ($reason): elas podem ou não ter sido aplicadas. A tabela foi lida de novo; compare-a com o que pretendia.';
  }

  @override
  String structureLostPartly(int applied, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      applied,
      locale: localeName,
      other: 'depois de $applied instruções terem efeito',
      one: 'depois de 1 instrução ter efeito',
      zero: 'antes de qualquer instrução ter efeito',
    );
    return 'A conexão foi perdida ($reason) $_temp0; a tabela foi lida de novo. Esta instrução pode ou não ter sido aplicada:';
  }

  @override
  String get structureNotRun => 'Estas não foram executadas:';

  @override
  String structureAppliedBefore(String driver) {
    return '$driver confirma cada instrução: as anteriores tiveram efeito e a tabela foi lida de novo.';
  }

  @override
  String get readOnlySource => 'Somente leitura';

  @override
  String get readOnlySourceHint =>
      'O banco recusa alterações, para que nada mude por acidente. Um console pode desligar isso com SQL; só as permissões do usuário impedem.';

  @override
  String get readOnlySourceTooltip =>
      'Somente leitura: o banco recusa alterações';

  @override
  String get readOnlyDetail => 'somente leitura';

  @override
  String get readOnlySourceBlocked =>
      'A fonte de dados é somente leitura: aqui suas linhas não podem ser alteradas nem importadas.';

  @override
  String get readOnlyStructure =>
      'A fonte de dados é somente leitura: as alterações podem ser preparadas e abertas em um console, mas não executadas aqui.';

  @override
  String get actionMakeReadOnly => 'Tornar somente leitura';

  @override
  String get actionAllowChanges => 'Permitir alterações';

  @override
  String get actionColour => 'Cor';

  @override
  String get colourNone => 'Nenhuma';

  @override
  String get colourRed => 'Vermelho';

  @override
  String get colourOrange => 'Laranja';

  @override
  String get colourYellow => 'Amarelo';

  @override
  String get colourGreen => 'Verde';

  @override
  String get colourTeal => 'Azul-petróleo';

  @override
  String get colourBlue => 'Azul';

  @override
  String get colourPurple => 'Roxo';

  @override
  String get colourPink => 'Rosa';

  @override
  String get colourGrey => 'Cinza';

  @override
  String dropSchemaTitle(String name) {
    return 'Eliminar o esquema $name?';
  }

  @override
  String dropDatabaseTitle(String name) {
    return 'Eliminar a base de dados $name?';
  }

  @override
  String get dropSchemaWarning =>
      'O esquema é eliminado no servidor e os separadores das suas tabelas são fechados. Não é possível anular.';

  @override
  String get dropDatabaseWarning =>
      'A base de dados é eliminada no servidor com todas as tabelas e respetivas linhas, e os seus separadores são fechados. Não é possível anular.';

  @override
  String dropDefaultDatabaseWarning(String name) {
    return '$name é a base de dados padrão da fonte de dados, que ficará sem nenhuma.';
  }

  @override
  String get dropSchemaCascade =>
      'CASCADE: eliminar também todo o conteúdo e o que depende dele. Sem isto, só é possível eliminar um esquema vazio';

  @override
  String dropTablesTitle(int count) {
    return 'Eliminar as tabelas selecionadas ($count)?';
  }

  @override
  String dropViewsTitle(int count) {
    return 'Eliminar as vistas selecionadas ($count)?';
  }

  @override
  String dropTablesAndViewsTitle(int count) {
    return 'Eliminar as tabelas e vistas selecionadas ($count)?';
  }

  @override
  String dropSchemasTitle(int count) {
    return 'Eliminar os esquemas selecionados ($count)?';
  }

  @override
  String dropDatabasesTitle(int count) {
    return 'Eliminar as bases de dados selecionadas ($count)?';
  }

  @override
  String truncateTablesTitle(int count) {
    return 'Eliminar todas as linhas das tabelas selecionadas ($count)?';
  }

  @override
  String removeSourcesTitle(int count) {
    return 'Remover as fontes de dados selecionadas ($count)?';
  }

  @override
  String get dropSeveralWarning =>
      'São eliminados com todo o conteúdo e os seus separadores são fechados. Não é possível anular.';

  @override
  String get truncateSeveralWarning =>
      'As tabelas mantêm-se, todas as suas linhas são eliminadas. Não é possível anular.';

  @override
  String get removeSourcesWarning =>
      'As fontes de dados são removidas da lista com as definições de ligação e as palavras-passe guardadas. As bases de dados não são alteradas.';

  @override
  String changePartlyMade(int done, int total) {
    return 'Concluído: $done de $total. As instruções restantes são mostradas aqui.';
  }

  @override
  String tableNotWritable(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'calculatedColumns':
          'Esta tabela tem colunas calculadas, que não são gravadas aqui.',
      'columnType':
          'Esta tabela tem uma coluna de um tipo que não é gravado aqui.',
      'oldFormat': 'Os ficheiros do Access 97 não são alterados aqui.',
      'openInAccess':
          'O Access tem este ficheiro aberto; feche-o lá para o alterar aqui.',
      'linkedTable': 'Esta tabela está ligada a partir de outro ficheiro, que aqui é lido mas não alterado.',
      'other': 'Os ficheiros do Access 97 não são alterados aqui.',
    });
    return '$_temp0';
  }

  @override
  String structureNotAltered(String driver) {
    return 'As definições de tabelas dos ficheiros $driver não são alteradas aqui: as alterações podem ser preparadas e abertas numa consola.';
  }

  @override
  String get treeForms => 'Formulários';

  @override
  String get formFirstRecord => 'Primeiro registo';

  @override
  String get formPreviousRecord => 'Registo anterior';

  @override
  String get formNextRecord => 'Registo seguinte';

  @override
  String get formLastRecord => 'Último registo';

  @override
  String formRecordOf(int current, int count) {
    return 'Registo $current de $count';
  }

  @override
  String formReadOnly(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'form': 'O próprio formulário não permite edições.',
      'source': 'Os registos do formulário não são linhas de uma tabela deste ficheiro, por isso só são mostrados.',
      'noKey': 'A chave primária da tabela do formulário não está entre os seus campos, por isso as linhas não podem ser encontradas para as alterar.',
      'other': 'A tabela do formulário não pode ser alterada aqui, ou a origem de dados é só de leitura.',
    });
    return '$_temp0';
  }

  @override
  String formVbaNotRun(String handler) {
    return 'Isto executa código VBA ($handler), que aqui não é executado.';
  }

  @override
  String formActionNotRun(String action) {
    return 'A ação de macro $action não é executada aqui.';
  }

  @override
  String formMacroFailed(String message) {
    return 'Não foi possível executar a macro: $message';
  }

  @override
  String get formNewRecord => 'Novo registro';

  @override
  String get formNewRecordShown => 'Novo registro';

  @override
  String get formSaveRecord => 'Salvar registro';

  @override
  String get formCancelRecord => 'Descartar o novo registro';

  @override
  String get formDeleteRecord => 'Excluir registro';

  @override
  String formDeleteRecordTitle(String table) {
    return 'Excluir este registro de $table?';
  }

  @override
  String get formDeleteRecordWarning =>
      'A linha é excluída do arquivo na hora e não pode ser restaurada.';

  @override
  String get treeModules => 'Módulos';

  @override
  String get vbaShownNotRun => 'O código VBA é mostrado aqui, não executado.';

  @override
  String vbaModuleMissing(String module) {
    return 'O arquivo não tem um módulo VBA chamado $module.';
  }

  @override
  String vbaProcedureMissing(String procedure) {
    return 'O VBA do arquivo não tem o procedimento $procedure.';
  }

  @override
  String get vbaOpenModule => 'Abrir módulo';

  @override
  String vbaCodeTitle(String procedure) {
    return 'VBA: $procedure';
  }

  @override
  String get treeReports => 'Relatórios';

  @override
  String get reportRefresh => 'Paginar de novo';

  @override
  String get reportZoomOut => 'Reduzir';

  @override
  String get reportZoomIn => 'Ampliar';

  @override
  String get reportFitWidth => 'Ajustar à largura';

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
          '$count expressões não puderam ser calculadas; seus controles mostram #Error:',
      one: 'Uma expressão não pôde ser calculada; seus controles mostram #Error:',
    );
    return '$_temp0\n$reasons';
  }

  @override
  String reportPageLabel(int number) {
    return 'Página $number';
  }

  @override
  String get macroChangeTitle => 'Executar uma instrução que altera linhas?';

  @override
  String get macroChangeWarning =>
      'A macro do formulário executa-a no ficheiro de imediato; as linhas alteradas não podem ser restauradas.';

  @override
  String get macroChangeRun => 'Executar';

  @override
  String passwordTitle(String name) {
    return 'Palavra-passe de $name';
  }

  @override
  String get passwordWrong => 'Esta palavra-passe não abre o ficheiro.';

  @override
  String get passwordRemember =>
      'Lembrar no porta-chaves do ambiente de trabalho';

  @override
  String get passwordOpen => 'Abrir';

  @override
  String get cellMenuAttachFile => 'Anexar um ficheiro…';

  @override
  String get cellMenuSaveAttachments => 'Guardar os anexos…';

  @override
  String attachmentsSaved(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ficheiros guardados em $folder',
      one: '1 ficheiro guardado em $folder',
    );
    return '$_temp0';
  }

  @override
  String get fontBuiltIn => 'incluído';

  @override
  String get fontDesktop => 'tipo de letra do ambiente de trabalho';

  @override
  String get commandFieldHint => 'Ir para uma tabela, aba ou configuração…';

  @override
  String get statusCommands => 'Comandos';

  @override
  String get statusTransactionOpen => 'Transação aberta';

  @override
  String get explorerTitle => 'Fontes de dados';

  @override
  String get readOnlyTag => 'RO';

  @override
  String get sshTag => 'SSH';

  @override
  String get sshTagTooltip => 'Conecta por um túnel SSH';

  @override
  String get sourceConnected => 'Conectada';

  @override
  String get sourceNotConnected => 'Não conectada';

  @override
  String sourcesActive(int count) {
    return '$count ativas';
  }

  @override
  String pendingChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alterações não salvas',
      one: '1 alteração não salva',
    );
    return '$_temp0';
  }

  @override
  String pendingCells(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count células',
      one: '1 célula',
    );
    return '$_temp0';
  }

  @override
  String pendingAddedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linhas novas',
      one: '1 linha nova',
    );
    return '$_temp0';
  }

  @override
  String pendingDeletedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linhas excluídas',
      one: '1 linha excluída',
    );
    return '$_temp0';
  }

  @override
  String get showSqlButton => 'Ver SQL';

  @override
  String get revertButton => 'Reverter';

  @override
  String get pendingTabTooltip => 'Alterações ainda não enviadas';

  @override
  String get settingsAppearanceDescription =>
      'Tema, cores, fontes e tamanho da interface. As alterações valem na hora.';

  @override
  String get settingsTabsDescription => 'Onde ficam as abas.';

  @override
  String get settingsDataViewsDescription => 'Como a grade mostra as linhas.';

  @override
  String get settingsEditorDescription => 'Fonte do editor SQL.';

  @override
  String get settingsKeymapDescription =>
      'As teclas de cada comando. Um comando pode ter várias; pressione uma na busca para achar seu comando.';

  @override
  String get settingsBackupDescription =>
      'Suas configurações num arquivo próprio, para guardar ou levar a outro computador.';

  @override
  String get settingsPrivacyDescription =>
      'O que o app guarda no seu computador e o que envia.';

  @override
  String get settingsAboutDescription =>
      'A versão, suas atualizações e onde relatar um problema.';

  @override
  String get settingChanged => 'alterada';

  @override
  String get settingResetTooltip => 'Voltar ao padrão';

  @override
  String get settingsChangedNote =>
      'Configurações alteradas ficam marcadas; cada marca volta ao padrão.';

  @override
  String get settingsResetAll => 'Redefinir tudo';

  @override
  String settingsResetAllTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Redefinir $count configurações ao padrão?',
      one: 'Redefinir 1 configuração ao padrão?',
    );
    return '$_temp0';
  }

  @override
  String get settingsResetAllWarning => 'Os valores escolhidos são perdidos.';

  @override
  String columnCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colunas',
      one: '1 coluna',
    );
    return '$_temp0';
  }

  @override
  String get primaryKeyTooltip => 'Chave primária';

  @override
  String get foreignKeyTooltip => 'Chave estrangeira';

  @override
  String get noRelations =>
      'Nenhuma tabela referencia esta, e ela não referencia nenhuma.';

  @override
  String get referencesTitle => 'Referencia';

  @override
  String get referencedByTitle => 'Referenciada por';

  @override
  String get structureTitle => 'Estrutura';

  @override
  String get relationsTitle => 'Relações';

  @override
  String get searchKeySelect => 'escolher';

  @override
  String get searchKeyOpen => 'abrir';

  @override
  String get searchKeyNextCategory => 'próxima categoria';

  @override
  String get actionPinTable => 'Fixar no topo';

  @override
  String get actionUnpinTable => 'Desafixar';

  @override
  String get settingConfirmSubmitTitle => 'Confirmar antes de enviar';

  @override
  String get settingConfirmSubmitDescription =>
      'Mostra as instruções que gravam as alterações de uma tabela antes de executá-las.';

  @override
  String get settingConfirmSubmitKeywords =>
      'salvar,commit,sql,prévia,confirmar';

  @override
  String confirmSubmitTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Executar $count instruções?',
      one: 'Executar 1 instrução?',
    );
    return '$_temp0';
  }

  @override
  String get confirmSubmitWarning =>
      'Elas gravam as alterações no banco de dados.';

  @override
  String get menuFile => 'Arquivo';

  @override
  String get menuEdit => 'Editar';

  @override
  String get menuView => 'Exibir';

  @override
  String get menuQuery => 'Consulta';

  @override
  String get menuWindow => 'Janela';

  @override
  String get settingsCategoryExplorer => 'Árvore do banco de dados';

  @override
  String get settingsExplorerDescription =>
      'Como a árvore à esquerda mostra as fontes de dados e seu conteúdo.';

  @override
  String get settingGroupTablesTitle => 'Agrupar tabelas por prefixo';

  @override
  String get settingGroupTablesDescription =>
      'Uma pasta com 30 tabelas ou mais agrupa as que começam igual, como members_….';

  @override
  String get settingGroupTablesKeywords => 'prefixo,grupo,pasta,árvore,tabelas';

  @override
  String get settingGroupTabsTitle => 'Agrupar abas por fonte de dados';

  @override
  String get settingGroupTabsDescription =>
      'As abas de cada fonte de dados na coluna têm o nome dela em cima.';

  @override
  String get settingGroupTabsKeywords =>
      'grupo,fonte de dados,conexão,abas,coluna,título';

  @override
  String get settingGroupTabsOnlyInColumn =>
      'Só para abas em uma coluna à direita: coloque a posição das abas em Direita.';

  @override
  String get settingWindowButtonsTitle => 'Botões da janela';

  @override
  String get settingWindowButtonsDescription =>
      'Os botões da barra de título. Num gestor de janelas em mosaico as janelas raramente são minimizadas ou maximizadas, e Fechar pode bastar.';

  @override
  String get settingWindowButtonsKeywords =>
      'barra de título, minimizar, maximizar, fechar, ocultar, mosaico, gestor de janelas, niri, sway, hyprland';

  @override
  String get settingWindowButtonsDesktopBar =>
      'O ambiente de trabalho desenha a barra de título desta janela e os seus botões.';
}
