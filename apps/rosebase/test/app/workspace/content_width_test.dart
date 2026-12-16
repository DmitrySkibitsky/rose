import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/app/workspace_tabs.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/features/query/rows_toolbar.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/fake_connection.dart';
import '../../support/workspace.dart';

void main() {
  setUpWorkspace();

  Future<void> openPeople(WidgetTester tester) async {
    final container = await pumpApp(tester);
    container
        .read(workspaceProvider.notifier)
        .openTable(db.profiles().single, 'people');
    await tester.pumpAndSettle();
    fake
      ..emit(const QueryColumns(['id', 'name']))
      ..emit(QueryRows(people([(1, 'Ann')])))
      ..finish(rows: 1);
    await tester.pumpAndSettle();
  }

  Finder handles() => find.byWidgetPredicate(
    (w) => w is MouseRegion && w.cursor == SystemMouseCursors.resizeColumn,
  );

  double contentWidth(WidgetTester tester) =>
      tester.getSize(find.byType(RowsToolbar)).width;

  testDesktop('a table\'s toolbar keeps its actions up to Submit in the '
      'least width of the content', (tester) async {
    await openPeople(tester);
    final bar = find.descendant(
      of: find.byType(RowsToolbar),
      matching: find.byType(ToolbarRow),
    );
    // The row's own render object lays out every action, the hidden too.
    var row = tester.renderObject(bar);
    var actions = <RenderBox>[];
    while (true) {
      actions = [];
      row.visitChildren((c) => actions.add(c as RenderBox));
      if (actions.length != 1) break;
      row = actions.single;
    }
    final submit = tester.renderObject(
      find.descendant(of: bar, matching: find.byIcon(Icons.arrow_upward)),
    );
    bool holds(RenderObject action) {
      for (RenderObject? o = submit; o != null; o = o.parent) {
        if (o == action) return true;
      }
      return false;
    }

    final upToSubmit = actions
        .take(actions.indexWhere(holds) + 1)
        .fold(0.0, (width, a) => width + a.size.width);
    final more = actions.last.size.width;
    final least = WorkspaceTabs.contentMinWidth(
      tester.element(find.byType(RowsToolbar)),
    );
    expect(upToSubmit + more, lessThanOrEqualTo(least));
  });

  for (final placement in TabPlacement.values) {
    testDesktop('the panes beside the content leave it its least width, '
        'tabs ${placement.name}', (tester) async {
      db.setSetting('tab_placement', placement.name);
      await openPeople(tester);
      final least = WorkspaceTabs.contentMinWidth(
        tester.element(find.byType(RowsToolbar)),
      );
      // The explorer's handle first: it is left of the tab column's.
      for (var i = 0; i < handles().evaluate().length; i++) {
        final drag = await tester.startGesture(
          tester.getCenter(handles().at(i)),
        );
        await drag.moveBy(
          Offset(placement == .top || i == 0 ? 2000 : -2000, 0),
        );
        await drag.up();
        await tester.pumpAndSettle();
        // Down to the least, give or take the handle's rounding.
        expect(contentWidth(tester), inInclusiveRange(least, least + 2));
      }
    });
  }
}
