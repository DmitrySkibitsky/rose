// A report's records laid out on its pages, as Access prints them
// (docs/architecture/008-access.md#reports). Lengths are in twips.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/table_data.dart';
import '../drivers/database_connection.dart';
import '../drivers/form_design.dart';
import '../drivers/query_all.dart';
import 'connection_providers.dart';
import 'form_records.dart';
import 'schema_providers.dart';
import 'tab_lifetime.dart';
import 'workspace.dart';

/// Reads the rows of an Access SQL query.
typedef ReportReader = Future<TableData> Function(String sql);

/// Reads the design of a report by its name: a subreport's.
typedef ReportDesigns = Future<FormDesign> Function(String name);

/// A section as printed: where its top left corner is, from the paper's
/// (or, in a subreport, from its control's), and what its controls show.
final class const PrintedSection({
  required final FormSection section,
  required final int left,
  required final int top,

  /// The text each control shows, by its name in lower case: a field's
  /// value, or an expression's, `#Error` when it cannot be computed.
  final Map<String, String?> values = const {},

  /// What a subreport control shows, by its name in lower case: the
  /// subreport's sections, from the control's corner.
  final Map<String, List<PrintedSection>> subreports = const {},
});

final class const PrintedPage(final List<PrintedSection> sections);

/// A report laid out: its pages, and why an expression of it could not be
/// computed, once per expression.
final class const ReportLayout({
  required final FormDesign design,
  required final List<PrintedPage> pages,
  final List<String> errors = const [],
});

/// What a control shows when its expression cannot be computed, as Access.
const reportError = '#Error';

/// Lays [design]'s records out on its pages, reading them with [read].
Future<ReportLayout> layoutReport(
  FormDesign design, {
  required ReportReader read,
  required ReportDesigns designs,
}) async {
  final errors = <String>{};
  final flow = _Flow(design, recordSourceQuery(design), read, designs, errors);
  final items = await flow.items(depth: 0);
  final page = design.page ?? const ReportPage();
  final pages = _paginate(design, page, items);
  await _pageSections(design, page, pages, flow, errors);
  return ReportLayout(
    design: design,
    pages: [for (final p in pages) PrintedPage(p.sections)],
    errors: [...errors],
  );
}

/// A section to print, in the order it is printed, before pages are known.
final class _Item({
  required final FormSection section,
  required final Map<String, String?> values,

  /// The record it was printed for: a page header shows the first one on
  /// its page.
  final Map<String, String?>? record,
  final Map<String, List<PrintedSection>> subreports = const {},

  /// The group headers to print again if a page starts before it.
  final List<_Item> repeats = const [],
});

/// The sections of one report or subreport in the order they print: its
/// header, its groups' headers and footers around its records, its footer.
class _Flow(
  final FormDesign design,
  final String? source,
  final ReportReader read,
  final ReportDesigns designs,
  final Set<String> errors,
) {
  /// Of each group, the expression its records are sorted and grouped by.
  late final List<String> _keys;

  /// The records, sorted, with `__g<n>` for each group's key.
  String? _sorted;

  Future<List<_Item>> items({required int depth}) async {
    final records = await _records();
    final out = <_Item>[];
    final running = <String, num>{};
    final previous = <String, String?>{};

    Future<void> add(
      FormSection? section,
      Map<String, String?> values, {
      Map<String, String?>? record,
      List<_Item> repeats = const [],
    }) async {
      if (section == null || !section.visible) return;
      final shown = {...values};
      for (final c in _controls(section)) {
        final key = c.name.toLowerCase();
        // A control bound to a field shows it by its own name.
        if (c.field case final field? when !shown.containsKey(key)) {
          shown[key] = values[field.toLowerCase()];
        }
        if (c.runningSum != 0) {
          final total =
              (running[key] ?? 0) + (num.tryParse(shown[key] ?? '') ?? 0);
          running[key] = total;
          shown[key] = _number(total);
        }
        if (c.hideDuplicates) {
          final value = shown[key];
          if (previous.containsKey(key) && previous[key] == value) {
            shown[key] = null;
          }
          previous[key] = value;
        }
      }
      out.add(
        _Item(
          section: section,
          values: shown,
          record: record,
          subreports: await _subreports(section, record ?? values, depth),
          repeats: repeats,
        ),
      );
    }

    void resetRunning(FormSection? section, {required bool group}) {
      if (section == null) return;
      for (final c in _controls(section)) {
        if (c.runningSum == 1 || (!group && c.runningSum == 2)) {
          running.remove(c.name.toLowerCase());
        }
      }
    }

    final header = design.section(.header);
    final footer = design.section(.footer);
    final detail = design.section(.detail);
    final whole = await _totals(null, [?header, ?footer]);
    await add(header, whole[''] ?? const {});

    final groups = design.groups;
    final groupTotals = [
      for (final (level, _) in groups.indexed)
        await _totals(level, [
          ?design.section(.groupHeader, level: level),
          ?design.section(.groupFooter, level: level),
        ]),
    ];
    String keyOf(Map<String, String?> record, int level) =>
        [for (var l = 0; l <= level; l++) record['__g$l'] ?? '\u0000']
            .join('\u0001');

    final open = <int, _Item>{};
    Future<void> footers(Map<String, String?> record, int from) async {
      for (var level = groups.length - 1; level >= from; level--) {
        open.remove(level);
        if (!groups[level].footer) continue;
        final section = design.section(.groupFooter, level: level);
        await add(section, {
          ...record,
          ...?groupTotals[level][keyOf(record, level)],
        }, record: record);
      }
    }

    for (final (i, record) in records.indexed) {
      var changed = groups.length;
      if (i == 0) {
        changed = 0;
      } else {
        for (var level = 0; level < groups.length; level++) {
          if (record['__g$level'] != records[i - 1]['__g$level']) {
            changed = level;
            break;
          }
        }
        await footers(records[i - 1], changed);
      }
      for (var level = changed; level < groups.length; level++) {
        if (!groups[level].header) continue;
        final section = design.section(.groupHeader, level: level);
        // A group starts: what adds up over it starts again.
        resetRunning(detail, group: true);
        await add(section, {
          ...record,
          ...?groupTotals[level][keyOf(record, level)],
        }, record: record);
        if (section != null &&
            section.visible &&
            section.repeatSection &&
            out.isNotEmpty) {
          open[level] = out.last;
        }
      }
      await add(
        detail,
        record,
        record: record,
        repeats: [for (final l in open.keys.toList()..sort()) open[l]!],
      );
    }
    if (records.isNotEmpty) await footers(records.last, 0);
    await add(footer, whole[''] ?? const {});
    return out;
  }

  /// Every control of [section], those inside others too.
  Iterable<FormControl> _controls(FormSection section) sync* {
    Iterable<FormControl> all(List<FormControl> controls) sync* {
      for (final c in controls) {
        yield c;
        yield* all(c.children);
      }
    }

    yield* all(section.controls);
  }

  /// The records, sorted by the groups, each with its fields and the
  /// values of the detail's controls by name, in lower case.
  Future<List<Map<String, String?>>> _records() async {
    final source = this.source;
    if (source == null) {
      _keys = const [];
      return [const {}];
    }
    final columns = (await _tryRead(
      'SELECT * FROM ($source) AS [r] WHERE 1 = 0',
    ))?.columns.map((c) => c.name).toList();
    if (columns == null) return const [];
    _keys = [for (final g in design.groups) _expressionOf(g.field, columns)];
    // SQLite names the second of two columns of one name `Name:1`, which
    // the report's expressions call `Name` where it has no first.
    final names = {for (final c in columns) c.toLowerCase()};
    final fields = [
      for (final c in columns)
        switch (RegExp(r'^(.*):\d+$').firstMatch(c)) {
          final m? when !names.contains(m[1]!.toLowerCase()) =>
            '[r].[${c.replaceAll(']', ']]')}] AS [${m[1]!.replaceAll(']', ']]')}]',
          _ => '[r].[${c.replaceAll(']', ']]')}]',
        },
    ];
    final sorted = _sorted = [
      'SELECT ${fields.join(', ')}',
      for (final (i, k) in _keys.indexed) ', ($k) AS [__g$i]',
      ' FROM ($source) AS [r]',
    ].join();
    final order = [
      for (final (i, g) in design.groups.indexed)
        '[__g$i]${g.descending ? ' DESC' : ''}',
    ];
    final orderBy = order.isEmpty ? '' : ' ORDER BY ${order.join(', ')}';
    final detail = design.section(.detail);
    final expressions = <String, String>{
      if (detail != null)
        for (final c in _controls(detail))
          if (c.controlSource.startsWith('=') && c.type != .subform)
            c.name.toLowerCase(): c.controlSource.substring(1),
    };
    final rows = await _withExpressions(
      'SELECT *',
      'FROM ($sorted) AS [s]$orderBy',
      expressions,
    );
    if (rows == null) return const [];
    return [
      for (var r = 0; r < rows.rowCount; r++)
        {
          for (final (c, column) in rows.columns.indexed)
            if (!column.name.startsWith('__e'))
              column.name.toLowerCase(): _value(rows, r, c),
          ..._namedValues(rows, r, expressions.keys),
        },
    ];
  }

  /// The values of the expressions of [sections], by group key, for the
  /// groups of [level] (all of them for null, as one key `''`).
  Future<Map<String, Map<String, String?>>> _totals(
    int? level,
    List<FormSection> sections,
  ) async {
    final expressions = <String, String>{
      for (final s in sections)
        for (final c in _controls(s))
          if (c.controlSource.startsWith('=') && c.type != .subform)
            c.name.toLowerCase(): c.controlSource.substring(1),
    };
    final sorted = _sorted;
    // A source that failed has said why; its totals have nothing to add.
    if (expressions.isEmpty || (sorted == null && source != null)) {
      return const {};
    }
    if (sorted == null) {
      // An unbound report: its expressions over nothing.
      final rows = await _withExpressions(
        'SELECT 1 AS [none]',
        '',
        expressions,
      );
      return {
        if (rows != null && rows.rowCount > 0)
          '': _namedValues(rows, 0, expressions.keys),
      };
    }
    final keys = [
      if (level != null)
        for (var l = 0; l <= level; l++) '[__g$l]',
    ];
    final rows = await _withExpressions(
      keys.isEmpty ? 'SELECT 1 AS [none]' : 'SELECT ${keys.join(', ')}',
      'FROM ($sorted) AS [s]'
      '${keys.isEmpty ? '' : ' GROUP BY ${keys.join(', ')}'}',
      expressions,
    );
    if (rows == null) return const {};
    return {
      for (var r = 0; r < rows.rowCount; r++)
        [for (var l = 0; l < keys.length; l++) _value(rows, r, l) ?? '\u0000']
            .join('\u0001'): _namedValues(
          rows,
          r,
          expressions.keys,
        ),
    };
  }

  /// [select] with each of [expressions] (by control name) as `__e<n>`,
  /// [from] after it; an expression that fails is `#Error` alone, with the
  /// others computed.
  Future<TableData?> _withExpressions(
    String select,
    String from,
    Map<String, String> expressions,
  ) async {
    final names = expressions.keys.toList();
    String query(Map<int, String> shown) => [
      select,
      for (final i in shown.keys) ', (${shown[i]}) AS [__e$i]',
      ' $from',
    ].join();
    final all = {
      for (final (i, n) in names.indexed)
        i: _withoutPageNumbers(expressions[n]!),
    };
    final rows = await _tryRead(query(all), quiet: true);
    if (rows != null) return rows;
    final working = <int, String>{};
    for (final MapEntry(key: i, value: e) in all.entries) {
      if (await _tryRead(query({i: e})) != null) working[i] = e;
    }
    final failed = {
      for (final i in all.keys)
        if (!working.containsKey(i)) i: "'$reportError'",
    };
    return _tryRead(query({...working, ...failed}));
  }

  Future<TableData?> _tryRead(String sql, {bool quiet = false}) async {
    try {
      return await read(sql);
    } on SqlException catch (e) {
      if (!quiet) errors.add(e.message);
      return null;
    }
  }

  /// The subreports of [section] for one of its instances, linked to
  /// [record] by their child and master fields.
  Future<Map<String, List<PrintedSection>>> _subreports(
    FormSection section,
    Map<String, String?> record,
    int depth,
  ) async {
    final out = <String, List<PrintedSection>>{};
    // A subreport that holds itself stops, as Access does, a few deep.
    if (depth > 3) return out;
    for (final c in _controls(section)) {
      if (c.type != .subform || c.sourceObject.isEmpty) continue;
      final name = c.sourceObject.replaceFirst(
        RegExp('^(Report|Form)\\.', caseSensitive: false),
        '',
      );
      try {
        final child = await designs(name);
        String unbracketed(String f) =>
            f.trim().replaceAll(RegExp(r'^\[|\]$'), '').toLowerCase();
        // The child fields as its source names its columns.
        final source = recordSourceQuery(child);
        final probe = source == null
            ? null
            : await _tryRead('SELECT * FROM ($source) AS [r] WHERE 1 = 0');
        final columns = <String>[
          for (final column in probe?.columns ?? const <ColumnSpec>[])
            column.name,
        ];
        final sql = subformQuery(
          child,
          childFields: [
            for (final f in c.linkChildFields.split(';'))
              if (f.trim().isNotEmpty) '[${_columnOf(f, columns)}]',
          ].join(';'),
          masterValues: [
            for (final f in c.linkMasterFields.split(';'))
              if (f.trim().isNotEmpty) record[unbracketed(f)],
          ],
          forms: const {},
        );
        final flow = _Flow(child, sql, read, designs, errors);
        var top = 0;
        out[c.name.toLowerCase()] = [
          for (final item in await flow.items(depth: depth + 1))
            if (item.section.kind != .pageHeader &&
                item.section.kind != .pageFooter)
              () {
                final printed = PrintedSection(
                  section: item.section,
                  left: 0,
                  top: top,
                  values: item.values,
                  subreports: item.subreports,
                );
                top += item.section.height;
                return printed;
              }(),
        ];
      } on SqlException catch (e) {
        errors.add(e.message);
      }
    }
    return out;
  }
}

/// The expression of a group's field among [columns]: a field as it is,
/// or by the last part of a qualified name (`Table.Field`) as a query
/// names its column; an expression after `=` as it is.
String _expressionOf(
  String field,
  List<String> columns, {
  String qualifier = '',
}) {
  if (field.startsWith('=')) return _withoutPageNumbers(field.substring(1));
  return '$qualifier[${_columnOf(field, columns).replaceAll(']', ']]')}]';
}

/// The column of [columns] that [field] names: as it is, by the last part
/// of a qualified name (`Table.Field`), or with the `:1` SQLite gives the
/// second of two columns of one name; the field itself if none does.
String _columnOf(String field, List<String> columns) {
  final plain = field.trim().replaceAll(RegExp(r'^\[|\]$'), '');
  String bare(String c) => c.replaceFirst(RegExp(r':\d+$'), '').toLowerCase();
  for (final wanted in [
    plain.toLowerCase(),
    plain.split('.').last.toLowerCase(),
  ]) {
    for (final match in [
      (String c) => c.toLowerCase() == wanted,
      (String c) => bare(c) == wanted,
    ]) {
      if (columns.where(match).firstOrNull case final found?) return found;
    }
  }
  return plain;
}

/// [expression] with `[Page]` and `[Pages]` as 1: pages are numbered once
/// they are known, and only page sections show their numbers.
String _withoutPageNumbers(String expression) => expression
    .replaceAll(RegExp(r'\[Pages\]', caseSensitive: false), '1')
    .replaceAll(RegExp(r'\[Page\]', caseSensitive: false), '1');

String? _value(TableData rows, int r, int c) =>
    rows.isNull(r, c) ? null : rows.format(r, c);

Map<String, String?> _namedValues(
  TableData rows,
  int r,
  Iterable<String> names,
) {
  final out = <String, String?>{};
  for (final (i, name) in names.indexed) {
    for (final (c, column) in rows.columns.indexed) {
      if (column.name == '__e$i') out[name] = _value(rows, r, c);
    }
  }
  return out;
}

String _number(num n) =>
    n == n.truncateToDouble() ? '${n.toInt()}' : n.toString();

/// A page being filled.
final class _Page() {
  final sections = <PrintedSection>[];

  /// The first and the last record printed on it.
  Map<String, String?>? first;
  Map<String, String?>? last;

  /// Whether anything but its page header is on it, with height.
  var filled = false;
}

/// [items] on pages of [page], between each page's header and footer, a
/// section that does not fit on the next page; in columns where [page]
/// has several.
List<_Page> _paginate(FormDesign design, ReportPage page, List<_Item> items) {
  final pageHeader = design.section(.pageHeader);
  final pageFooter = design.section(.pageFooter);
  int heightOf(FormSection? s) => s == null || !s.visible ? 0 : s.height;
  final bottom = page.height - page.bottom - heightOf(pageFooter);
  final pages = <_Page>[];
  late _Page current;
  var y = 0;
  // Columns: the top they start at on the page, the one being filled, and
  // the height of the row being filled when records go across.
  var columnTop = 0;
  var column = 0;
  var rowHeight = 0;
  final columns = page.columns;
  final columnStep = page.columnWidth + page.columnSpacing;

  bool inColumns(FormSection s) =>
      columns > 1 &&
      (s.kind == .detail || s.kind == .groupHeader || s.kind == .groupFooter);

  void startPage() {
    current = _Page();
    pages.add(current);
    // Room for the page's header, which goes in once the page is known.
    y = page.top + heightOf(pageHeader);
    columnTop = y;
    column = 0;
    rowHeight = 0;
  }

  void place(_Item item) {
    final s = item.section;
    final h = s.height;
    int left = page.left;
    if (inColumns(s)) {
      if (page.downThenAcross) {
        if (y + h > bottom && y > columnTop) {
          if (column + 1 < columns) {
            column++;
            y = columnTop;
          } else {
            startPage();
          }
        }
        left += column * columnStep;
      } else {
        if (column >= columns) {
          y += rowHeight;
          column = 0;
          rowHeight = 0;
        }
        if (y + h > bottom && current.filled) {
          startPage();
        }
        left += column * columnStep;
      }
    } else {
      if (column > 0 || rowHeight > 0) {
        y += rowHeight;
        column = 0;
        rowHeight = 0;
      }
      if (y + h > bottom && current.filled) startPage();
    }
    current.sections.add(
      PrintedSection(
        section: s,
        left: left,
        top: y,
        values: item.values,
        subreports: item.subreports,
      ),
    );
    if (item.record case final record?) {
      current.first ??= record;
      current.last = record;
    }
    if (h > 0) current.filled = true;
    if (inColumns(s) && !page.downThenAcross) {
      column++;
      if (h > rowHeight) rowHeight = h;
    } else {
      y += h;
      columnTop = inColumns(s) ? columnTop : y;
    }
  }

  startPage();
  var pending = false;
  for (final item in items) {
    final s = item.section;
    final force = s.forceNewPage;
    // A new page is not started on one that holds nothing yet.
    if ((pending || force & 1 != 0) && current.filled) {
      startPage();
      item.repeats.forEach(place);
    }
    pending = false;
    final pagesBefore = pages.length;
    place(item);
    if (pages.length != pagesBefore && item.repeats.isNotEmpty) {
      // The record went on to a new page: its group headers go first.
      final record = current.sections.removeLast();
      y -= s.height;
      item.repeats.forEach(place);
      current.sections.add(
        PrintedSection(
          section: record.section,
          left: record.left,
          top: y,
          values: record.values,
          subreports: record.subreports,
        ),
      );
      y += s.height;
    }
    if (force & 2 != 0 && s.height > 0) pending = true;
  }
  return pages;
}

/// Puts each page's header and footer on it, their values from the first
/// and the last record on the page, `[Page]` and `[Pages]` theirs.
Future<void> _pageSections(
  FormDesign design,
  ReportPage page,
  List<_Page> pages,
  _Flow flow,
  Set<String> errors,
) async {
  final header = design.section(.pageHeader);
  final footer = design.section(.pageFooter);
  Map<String, String?>? last;
  for (final (i, p) in pages.indexed) {
    final first = p.first ?? last;
    last = p.last ?? first;
    if (header != null && header.visible) {
      var top = page.top;
      // The report's header comes before the first page's header: it moves
      // up into the room kept for the page's.
      if (i == 0 && p.sections.firstOrNull?.section.kind == .header) {
        final report = p.sections.first;
        p.sections[0] = PrintedSection(
          section: report.section,
          left: report.left,
          top: page.top,
          values: report.values,
          subreports: report.subreports,
        );
        top += report.section.height;
      }
      p.sections.insert(
        0,
        PrintedSection(
          section: header,
          left: page.left,
          top: top,
          values: await _pageValues(header, first ?? const {}, i, pages, flow),
        ),
      );
    }
    if (footer != null && footer.visible) {
      p.sections.add(
        PrintedSection(
          section: footer,
          left: page.left,
          top: page.height - page.bottom - footer.height,
          values: await _pageValues(footer, last ?? const {}, i, pages, flow),
        ),
      );
    }
  }
}

Future<Map<String, String?>> _pageValues(
  FormSection section,
  Map<String, String?> record,
  int index,
  List<_Page> pages,
  _Flow flow,
) async {
  final values = {...record};
  final expressions = <String, String>{
    for (final c in flow._controls(section))
      if (c.controlSource.startsWith('='))
        c.name.toLowerCase(): c.controlSource
            .substring(1)
            .replaceAll(
              RegExp(r'\[Pages\]', caseSensitive: false),
              '${pages.length}',
            )
            .replaceAll(
              RegExp(r'\[Page\]', caseSensitive: false),
              '${index + 1}',
            ),
  };
  if (expressions.isEmpty) return values;
  final fields = [
    for (final MapEntry(:key, :value) in record.entries)
      if (!key.startsWith('__'))
        '${recordLiteral(value)} AS [${key.replaceAll(']', ']]')}]',
  ];
  final from = fields.isEmpty
      ? '(SELECT 1 AS [none]) AS [record]'
      : '(SELECT ${fields.join(', ')}) AS [record]';
  final rows = await flow._withExpressions(
    'SELECT 1 AS [one]',
    'FROM $from',
    expressions,
  );
  if (rows != null && rows.rowCount > 0) {
    values.addAll(_namedValues(rows, 0, expressions.keys));
  }
  return values;
}

/// The pages of the report of [ReportTab] `tabId`, laid out over a
/// connection of their own, closed once they are.
final reportLayoutProvider = FutureProvider.autoDispose
    .family<ReportLayout, String>((ref, tabId) async {
      ref.keepWhileTabOpen(tabId);
      final tab = ref
          .read(workspaceProvider)
          .tabs
          .whereType<ReportTab>()
          .firstWhere((t) => t.id == tabId);
      final reader = await ref.read(
        schemaReaderProvider(tab.profile.id).future,
      );
      final design = await reader.reportDesign(tab.report);
      final connection = await ref.read(connectionOpenerProvider)(tab.profile);
      try {
        await setOpenForms(connection, openFormValues(ref, tab.profile.id));
        return await layoutReport(
          design,
          read: (sql) => queryAll(connection, sql),
          designs: reader.reportDesign,
        );
      } finally {
        await connection.close();
      }
    });
