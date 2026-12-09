import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/grid/render_data_grid.dart';

RenderDataGrid renderOf(WidgetTester tester) =>
    tester.allRenderObjects.whereType<RenderDataGrid>().single;

/// Global position of the middle of a cell, assuming it is scrolled into
/// view.
Offset cellCenter(WidgetTester tester, int row, int column) {
  final render = renderOf(tester);
  final layout = render.columnLayout;
  final local = Offset(
    render.gutterWidth +
        layout.startOf(column) +
        layout.widthOf(column) / 2 -
        render.horizontalOffset.pixels,
    render.style.headerHeight +
        (row + 0.5) * render.style.rowHeight -
        render.verticalOffset.pixels,
  );
  return render.localToGlobal(local);
}

/// Global rectangle of a cell, assuming it is scrolled into view.
Rect cellRect(WidgetTester tester, int row, int column) {
  final render = renderOf(tester);
  final width = render.columnLayout.widthOf(column);
  final height = render.style.rowHeight;
  return Rect.fromCenter(
    center: cellCenter(tester, row, column),
    width: width,
    height: height,
  );
}

/// Global position of the right edge of a column's header.
Offset headerEdge(WidgetTester tester, int column) {
  final render = renderOf(tester);
  return render.localToGlobal(
    Offset(
      render.gutterWidth +
          render.columnLayout.endOf(column) -
          render.horizontalOffset.pixels -
          1,
      10,
    ),
  );
}
