import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../drivers/form_design.dart';
import '../../l10n/l10n.dart';
import '../../state/report_layout.dart';
import '../../state/workspace.dart';
import '../forms/access_form_view.dart';

/// A report's pages as it prints them, one under another, at a zoom the
/// toolbar sets (docs/architecture/008-access.md#reports).
class const ReportView({super.key, required final ReportTab tab})
    extends ConsumerStatefulWidget {
  @override
  ConsumerState<ReportView> createState() => _ReportViewState();
}

class _ReportViewState() extends ConsumerState<ReportView> {
  /// Logical pixels per twip-pixel; null fits a page's width to the view.
  double? _zoom;

  static const _steps = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final layout = ref.watch(reportLayoutProvider(widget.tab.id));
    return Panel(
      headerPadding: EdgeInsets.zero,
      header: Row(
        children: [
          Expanded(
            child: ToolbarRow(
              actions: [
                ToolbarAction(
                  label: l.reportRefresh,
                  icon: Icons.refresh,
                  onPressed: () =>
                      ref.invalidate(reportLayoutProvider(widget.tab.id)),
                  child: IconButton(
                    tooltip: l.reportRefresh,
                    icon: const Icon(Icons.refresh, size: 18),
                    onPressed: () =>
                        ref.invalidate(reportLayoutProvider(widget.tab.id)),
                  ),
                ),
                ToolbarAction(
                  label: l.reportZoomOut,
                  icon: Icons.zoom_out,
                  startsGroup: true,
                  onPressed: () => _step(-1),
                  child: IconButton(
                    tooltip: l.reportZoomOut,
                    icon: const Icon(Icons.zoom_out, size: 18),
                    onPressed: () => _step(-1),
                  ),
                ),
                ToolbarAction(
                  label: l.reportZoomIn,
                  icon: Icons.zoom_in,
                  onPressed: () => _step(1),
                  child: IconButton(
                    tooltip: l.reportZoomIn,
                    icon: const Icon(Icons.zoom_in, size: 18),
                    onPressed: () => _step(1),
                  ),
                ),
                ToolbarAction(
                  label: l.reportFitWidth,
                  icon: Icons.fit_screen_outlined,
                  onPressed: () => setState(() => _zoom = null),
                  child: IconButton(
                    tooltip: l.reportFitWidth,
                    isSelected: _zoom == null,
                    icon: const Icon(Icons.fit_screen_outlined, size: 18),
                    onPressed: () => setState(() => _zoom = null),
                  ),
                ),
              ],
            ),
          ),
          if (layout case AsyncData(:final value))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Panel.inset),
              child: Text(
                l.reportPages(value.pages.length),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
      body: switch (layout) {
        AsyncData(:final value) => _Pages(layout: value, zoom: _zoom),
        AsyncError(:final error) => Padding(
          padding: const EdgeInsets.all(Panel.inset),
          child: Align(
            alignment: Alignment.topLeft,
            child: Alert(kind: .error, message: '$error'),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  /// The zoom one step up or down from the one set; from 100% while the
  /// page fits the width.
  void _step(int by) {
    final shown = _zoom ?? 1.0;
    setState(() {
      _zoom = by > 0
          ? _steps.firstWhere(
              (s) => s > shown + 0.01,
              orElse: () => _steps.last,
            )
          : _steps.lastWhere(
              (s) => s < shown - 0.01,
              orElse: () => _steps.first,
            );
    });
  }
}

class const _Pages({
  required final ReportLayout layout,
  required final double? zoom,
}) extends StatelessWidget {
  static const _gap = 16.0;

  @override
  Widget build(BuildContext context) {
    final page = layout.design.page ?? const ReportPage();
    final width = twips(page.width);
    final height = twips(page.height);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (layout.errors.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(Panel.inset),
            child: Alert(
              kind: .warning,
              message: context.l10n.reportErrors(
                layout.errors.length,
                layout.errors.join('\n'),
              ),
            ),
          ),
        Expanded(
          child: ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final fit = math.max(
                  0.1,
                  (constraints.maxWidth - 2 * _gap) / width,
                );
                final scale = zoom ?? fit;
                return GlidingScroll(
                  builder: (context, horizontal) => SingleChildScrollView(
                    controller: horizontal,
                    scrollDirection: .horizontal,
                    child: SizedBox(
                      width: math.max(
                        constraints.maxWidth,
                        width * scale + 2 * _gap,
                      ),
                      height: constraints.maxHeight,
                      child: GlidingScroll(
                        builder: (context, vertical) => ListView.builder(
                          controller: vertical,
                          padding: const EdgeInsets.all(_gap),
                          itemExtent: height * scale + _gap,
                          itemCount: layout.pages.length,
                          itemBuilder: (context, i) => Align(
                            alignment: Alignment.topCenter,
                            child: SizedBox(
                              width: width * scale,
                              height: height * scale,
                              child: FittedBox(
                                child: ReportPageView(
                                  design: layout.design,
                                  page: layout.pages[i],
                                  number: i + 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// One printed page at its size in pixels, 15 twips to a pixel.
class const ReportPageView({
  super.key,
  required final FormDesign design,
  required final PrintedPage page,
  required final int number,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final paper = design.page ?? const ReportPage();
    return Semantics(
      label: context.l10n.reportPageLabel(number),
      child: Container(
        width: twips(paper.width),
        height: twips(paper.height),
        decoration: const BoxDecoration(
          color: Color(0xFFFFFFFF),
          boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 4)],
        ),
        child: Stack(
          children: [
            for (final s in page.sections)
              _PrintedSectionView(
                section: s,
                width: s.section.kind.columns && paper.columns > 1
                    ? paper.columnWidth
                    : design.width,
              ),
          ],
        ),
      ),
    );
  }
}

extension on FormSectionKind {
  /// Whether it goes into a page's columns, where the report has several.
  bool get columns => switch (this) {
    .detail || .groupHeader || .groupFooter => true,
    .header || .footer || .pageHeader || .pageFooter => false,
  };
}

class const _PrintedSectionView({
  required final PrintedSection section,

  /// Twips.
  required final int width,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = section.section;
    return Positioned(
      left: twips(section.left),
      top: twips(section.top),
      width: twips(width),
      height: twips(s.height),
      child: ClipRect(
        child: ColoredBox(
          color: s.backColor == 0xFFFFFF
              ? const Color(0x00000000)
              : accessColor(s.backColor),
          child: Stack(
            children: [
              for (final c in s.controls)
                if (c.visible)
                  Positioned(
                    left: twips(c.left),
                    top: twips(c.top),
                    width: math.max(1, twips(c.width)),
                    height: math.max(1, twips(c.height)),
                    child: switch (section.subreports[c.name.toLowerCase()]) {
                      final sections? => ClipRect(
                        child: Stack(
                          children: [
                            for (final inner in sections)
                              _PrintedSectionView(
                                section: inner,
                                width: c.width,
                              ),
                          ],
                        ),
                      ),
                      null => FormControlView(
                        control: c,
                        value: section.values[c.name.toLowerCase()],
                      ),
                    },
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
