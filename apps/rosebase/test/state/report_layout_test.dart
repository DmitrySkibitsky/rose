import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/access_connection.dart';
import 'package:rosebase/drivers/form_design.dart';
import 'package:rosebase/drivers/query_all.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/state/report_layout.dart';

const _sports = 'test/drivers/access/data/SportsAdmin/Sports.accdb';

/// Reports laid out over real Access files
/// (docs/architecture/008-access.md#reports).
void main() {
  group('the reports of SportsAdmin', () {
    late AccessConnection connection;
    setUpAll(() async {
      connection = await AccessConnection.open(_sports, readOnly: true);
    });
    tearDownAll(() => connection.close());

    Future<ReportLayout> layout(String name) async => layoutReport(
      await connection.reportDesign(name),
      read: (sql) => queryAll(connection, sql),
      designs: connection.reportDesign,
    );

    test('are listed and read with their groups and page', () async {
      final reports = [
        for (final o in await connection.listObjects())
          if (o.kind == SchemaObjectKind.report) o.name,
      ];
      expect(reports, hasLength(42));
      final design = await connection.reportDesign('Competitor List');
      expect(
        [for (final g in design.groups) g.field],
        ['H_NAme', 'Fullname', 'PIN'],
      );
      expect(design.groups.first.header, isTrue);
      expect(design.groups.first.footer, isTrue);
      expect(design.groups[1].header, isFalse);
      // Letter, with margins of 1 cm.
      expect(design.page?.width, 12240);
      expect(design.page?.left, 567);
      expect(design.section(.groupHeader, level: 2)?.controls, isNotEmpty);
      final landscape = await connection.reportDesign(
        'Track (unlimited Lanes)',
      );
      expect(landscape.page!.width, greaterThan(landscape.page!.height));
      final overall = await connection.reportDesign('Statistics-Overall');
      expect(
        [
          for (final g in overall.groups)
            if (g.descending) g.field,
        ],
        ['GrandTotal'],
      );
    });

    test('put a page per house, its name in the page header', () async {
      final report = await layout('Competitor List');
      expect(report.pages.length, greaterThan(5));
      String? house(PrintedPage page) => page.sections
          .where((s) => s.section.kind == .pageHeader)
          .single
          .values['field115'];
      final houses = [for (final p in report.pages) house(p)];
      expect(houses.first, 'ASHER');
      expect(houses.toSet().length, greaterThan(3));
      for (final page in report.pages) {
        expect(page.sections.last.section.kind, FormSectionKind.pageFooter);
        final names = [
          for (final s in page.sections)
            if (s.section.kind == .detail) s.values['field98'],
        ];
        expect(names, isNotEmpty);
        // Nothing runs into the footer.
        final footer = page.sections.last.top;
        for (final s in page.sections) {
          if (s.section.kind == .pageFooter) continue;
          expect(s.top + s.section.height, lessThanOrEqualTo(footer));
        }
      }
    });

    test('read a crosstab query and fields SQLite renamed', () async {
      for (final name in [
        'Statistics-byPlace',
        'Statistics-CompetitorResultsbyEventTeam',
      ]) {
        final report = await layout(name);
        expect(report.errors, isEmpty, reason: name);
        expect(report.pages.first.sections, isNotEmpty, reason: name);
      }
    });

    test('lay records out in columns', () async {
      final tags = await layout('Name Tags');
      final lefts = {
        for (final s in tags.pages.first.sections)
          if (s.section.kind == .detail) s.left,
      };
      expect(lefts, hasLength(2));
    });

    test('lay a subreport out inside its control', () async {
      final summary = await layout('Name Tags');
      final withSubreport = [
        for (final p in summary.pages)
          for (final s in p.sections)
            if (s.subreports.isNotEmpty) s,
      ];
      expect(withSubreport, isNotEmpty);
    });
  });

  group('a report of its own', () {
    late Directory dir;
    late AccessConnection connection;

    setUp(() async {
      dir = Directory.systemTemp.createTempSync('rosebase_report');
      final path = File('test/drivers/access/data/common1V2010.accdb')
          .copySync('${dir.path}/db.accdb')
          .path;
      connection = await AccessConnection.open(path, readOnly: false);
      for (final (a, b, c) in [
        ('x1', 'one', 1),
        ('x2', 'one', 2),
        ('x3', 'two', 5),
      ]) {
        await queryAll(
          connection,
          "INSERT INTO Table1 (A, B, C) VALUES ('$a', '$b', $c)",
        );
      }
    });

    tearDown(() async {
      await connection.close();
      dir.deleteSync(recursive: true);
    });

    test('groups its records, sums them and numbers its pages', () async {
      const design = FormDesign(
        name: 'Own',
        recordSource: "SELECT * FROM Table1 WHERE A LIKE 'x*'",
        width: 5000,
        page: ReportPage(height: 3000, top: 100, bottom: 100),
        groups: [ReportGroup(field: 'B', header: true, footer: true)],
        sections: [
          FormSection(
            kind: .pageFooter,
            height: 300,
            controls: [
              FormControl(
                type: .textBox,
                name: 'Number',
                controlSource: '="Page " & [Page] & " of " & [Pages]',
              ),
            ],
          ),
          FormSection(
            kind: .groupHeader,
            height: 300,
            controls: [
              FormControl(type: .textBox, name: 'Group', controlSource: 'B'),
            ],
          ),
          FormSection(
            kind: .detail,
            height: 1000,
            controls: [
              FormControl(type: .textBox, name: 'A', controlSource: 'A'),
              FormControl(
                type: .textBox,
                name: 'Line',
                controlSource: '=1',
                runningSum: 1,
              ),
            ],
          ),
          FormSection(
            kind: .groupFooter,
            height: 300,
            controls: [
              FormControl(
                type: .textBox,
                name: 'Total',
                controlSource: '=Sum([C])',
              ),
            ],
          ),
        ],
      );
      final report = await layoutReport(
        design,
        read: (sql) => queryAll(connection, sql),
        designs: connection.reportDesign,
      );
      expect(report.errors, isEmpty);
      final printed = [
        for (final p in report.pages)
          for (final s in p.sections)
            switch (s.section.kind) {
              .groupHeader => 'group ${s.values['group']}',
              .detail => '${s.values['a']} #${s.values['line']}',
              .groupFooter => 'total ${s.values['total']}',
              .pageFooter => s.values['number'],
              _ => '${s.section.kind}',
            },
      ];
      // 2500 twips between the margins and the page footer: the first
      // group's footer goes on to the next page.
      expect(printed, [
        'group one',
        'x1 #1',
        'x2 #2',
        'Page 1 of 2',
        'total 3',
        'group two',
        'x3 #1',
        'total 5',
        'Page 2 of 2',
      ]);
    });
  });
}
