import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../drivers/form_design.dart';
import '../../l10n/l10n.dart';
import '../../state/form_records.dart';
import '../../state/macro_runner.dart';
import '../../state/schema_providers.dart';
import '../../state/workspace.dart';
import 'vba_module_view.dart';

/// A form of an Access file, drawn as its design lays it out
/// (docs/architecture/008-access.md#forms).
class const AccessFormView({super.key, required final FormTab tab})
    extends ConsumerStatefulWidget {
  @override
  ConsumerState<AccessFormView> createState() => _AccessFormViewState();
}

class _AccessFormViewState()
    extends ConsumerState<AccessFormView>
    implements MacroHost {
  late final _runner = MacroRunner(ref.read, widget.tab.id, this);
  var _opened = false;

  @override
  Future<void> messageBox(String message, {String title = ''}) =>
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: title.isEmpty ? null : Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.close),
            ),
          ],
        ),
      );

  @override
  Future<bool> confirmChange(String sql) async {
    if (!mounted) return false;
    final l = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => ConfirmDialog(
        title: l.macroChangeTitle,
        warning: l.macroChangeWarning,
        confirmLabel: l.macroChangeRun,
        content: SelectableText(
          sql,
          style: const TextStyle(fontFamily: 'monospace'),
        ),
        onConfirm: () => Navigator.of(context).pop(true),
      ),
    );
    return confirmed ?? false;
  }

  @override
  void notRun(MacroNotRun what) {
    if (!mounted) return;
    final l = context.l10n;
    final message = switch (what) {
      final VbaNotRun vba => () {
        unawaited(
          showDialog<void>(
            context: context,
            builder: (_) => VbaDialog(tab: widget.tab, vba: vba),
          ),
        );
        return null;
      }(),
      ActionNotRun(:final action) => l.formActionNotRun(action),
      MacroFailed(:final message) => l.formMacroFailed(message),
    };
    if (message != null) {
      showAlert(ScaffoldMessenger.of(context), .info, message);
    }
  }

  /// Runs the form's opening events once its records are read: macros
  /// only, without a word about VBA.
  void _open(FormDesign design) {
    if (_opened) return;
    _opened = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      for (final event in const ['OnOpen', 'OnLoad']) {
        if (design.events[event] case final handler?) {
          await _runner.runEvent(design, null, event, handler, quiet: true);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tab = widget.tab;
    final design = ref.watch(
      formDesignProvider((profileId: tab.profile.id, form: tab.form)),
    );
    final records = ref.watch(formRecordsProvider(tab.id));
    final notifier = ref.read(formRecordsProvider(tab.id).notifier);
    if (design case AsyncData(:final value) when !records.loading) {
      _open(value);
    }
    return switch (design) {
      AsyncData(:final value) => Column(
        crossAxisAlignment: .stretch,
        children: [
          if (records.error case final error?)
            Padding(
              padding: const EdgeInsets.all(Panel.inset),
              child: Alert(kind: .error, message: '$error'),
            ),
          Expanded(
            child: FormCanvas(
              design: value,
              values: records.values,
              canEdit: records.canEdit,
              onEdit: notifier.setValue,
              onRecordEdit: (record, field, value) =>
                  notifier.setValue(field, value, record: record),
              onSelect: (record) => selectRecord(notifier, records, record),
              controlBuilder: (control, section, values, onEdit) =>
                  _hostControl(
                    tab: tab,
                    form: value,
                    control: control,
                    section: section,
                    values: values,
                    onEdit: onEdit,
                    runner: _runner,
                  ),
              records: formRecordList(value, records),
            ),
          ),
          if (value.navigationButtons && value.recordSource.isNotEmpty)
            FormNavigationBar(records: records, notifier: notifier),
        ],
      ),
      AsyncError(:final error) => Padding(
        padding: const EdgeInsets.all(Panel.inset),
        child: Align(
          alignment: Alignment.topLeft,
          child: Alert(kind: .error, message: '$error'),
        ),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

/// The VBA an event would run, shown since it is not run: the procedure's
/// code, with a way to its module.
class const VbaDialog({
  super.key,
  required final FormTab tab,
  required final VbaNotRun vba,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final procedure = vba.procedure;
    final found = procedure == null
        ? null
        : ref.watch(
            vbaProcedureProvider((
              profileId: tab.profile.id,
              module: vba.module,
              procedure: procedure,
            )),
          );
    return AlertDialog(
      title: Text(l.vbaCodeTitle(procedure ?? vba.handler)),
      content: SizedBox(
        width: 720,
        height: 420,
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Alert(kind: .info, message: l.formVbaNotRun(vba.handler)),
            const SizedBox(height: 8),
            Expanded(
              child: switch (found) {
                AsyncData(value: (:final code, module: _)?) => VbaSource(
                  source: code,
                ),
                AsyncData() || null => Align(
                  alignment: Alignment.topLeft,
                  child: Alert(
                    kind: .warning,
                    message: l.vbaProcedureMissing(procedure ?? vba.handler),
                  ),
                ),
                AsyncError(:final error) => Align(
                  alignment: Alignment.topLeft,
                  child: Alert(kind: .error, message: '$error'),
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ],
        ),
      ),
      actions: [
        if (found case AsyncData(value: (:final module, code: _)?))
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              ref
                  .read(workspaceProvider.notifier)
                  .openModule(tab.profile, module, procedure: procedure);
            },
            icon: const Icon(Icons.code, size: 18),
            label: Text(l.vbaOpenModule),
          ),
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.close),
        ),
      ],
    );
  }
}

/// Draws [control] of [section] itself, given its record's [values] and
/// [onEdit] when its field can be changed; null leaves it to the canvas.
typedef FormControlBuilder = Widget? Function(
  FormControl control,
  FormSectionKind section,
  Map<String, String?> values,
  ValueChanged<String?>? onEdit,
);

/// Logical pixels of [twips]: 1440 twips an inch, 96 pixels an inch.
double twips(int twips) => twips / 15;

/// The records a continuous form or a datasheet shows, built as they come
/// into view.
final class const FormRecordList({
  required final int count,

  /// A record's values by field name in lower case.
  required final Map<String, String?> Function(int record) valuesAt,
  final int current = 0,
}) {
  static FormRecordList of(List<Map<String, String?>> records) =>
      FormRecordList(count: records.length, valuesAt: (r) => records[r]);
}

/// The sections of [design] one under another, at the size the design
/// gives them, with [values] (by field name in lower case) in the controls
/// bound to fields. A continuous form or a datasheet gives [records]: the
/// detail section is repeated for each, or each is a row of a grid of its
/// fields, between a header and a footer that stay in place.
class const FormCanvas({
  super.key,
  required final FormDesign design,
  final Map<String, String?> values = const {},
  final FormRecordList? records,

  /// Whether a field can be changed; null for a form that only shows.
  final bool Function(String field)? canEdit,

  /// Writes a field's new value, text as typed or null for Null.
  final void Function(String field, String? value)? onEdit,

  /// Writes a field of one of [records].
  final void Function(int record, String field, String? value)? onRecordEdit,

  /// Makes one of [records] the current one: a click in it.
  final ValueChanged<int>? onSelect,

  /// Draws the controls the canvas does not: subforms, combo boxes' lists,
  /// values of expressions.
  final FormControlBuilder? controlBuilder,
}) extends StatefulWidget {
  @override
  State<FormCanvas> createState() => _FormCanvasState();
}

class _FormCanvasState() extends State<FormCanvas> {
  /// The page each tab control shows, by its name.
  final _pages = <String, int>{};

  @override
  Widget build(BuildContext context) {
    final FormCanvas(:design, :values, :records, :canEdit, :onEdit) = widget;
    final sections = [
      for (final kind in FormSectionKind.values)
        if (kind.onScreen)
          if (design.section(kind) case final s? when s.visible) s,
    ];
    final datasheet = records != null && design.view == .datasheet;
    final columns = datasheet
        ? datasheetColumns(design)
        : const <FormControl>[];
    final selector = records != null && design.recordSelectors
        ? _selectorWidth
        : 0.0;
    final width = datasheet
        ? selector + columns.map(_columnWidth).fold(0.0, (a, b) => a + b)
        : selector +
              math.max(
                twips(design.width),
                [
                  for (final s in sections)
                    for (final c in s.controls) twips(c.left + c.width),
                ].fold(0.0, math.max),
              );

    Widget section(
      FormSection s, {
      Map<String, String?>? record,
      void Function(String field, String? value)? edit,
    }) => _Section(
      section: s,
      width: width - selector,
      values: record ?? values,
      canEdit: canEdit,
      onEdit: edit,
      pages: _pages,
      onPage: _showPage,
      controlBuilder: widget.controlBuilder,
    );

    final Widget body;
    if (records == null) {
      body = GlidingScroll(
        builder: (context, vertical) => SingleChildScrollView(
          controller: vertical,
          child: Column(
            crossAxisAlignment: .start,
            children: [for (final s in sections) section(s, edit: onEdit)],
          ),
        ),
      );
    } else {
      final detail = design.section(.detail);
      final rowHeight = datasheet
          ? UiFont.of(context).scale(22)
          : twips(detail?.height ?? 0);
      Widget recordAt(int r) {
        final record = records.valuesAt(r);
        void edit(String field, String? value) =>
            widget.onRecordEdit?.call(r, field, value);
        return Listener(
          behavior: .translucent,
          onPointerDown: (_) => widget.onSelect?.call(r),
          child: Row(
            crossAxisAlignment: .start,
            children: [
              if (selector > 0)
                _RecordSelector(
                  current: r == records.current,
                  height: rowHeight,
                ),
              if (datasheet)
                for (final c in columns)
                  _DatasheetCell(
                    control: c,
                    width: _columnWidth(c),
                    height: rowHeight,
                    values: record,
                    onEdit: _editOf(c, canEdit, edit),
                    controlBuilder: widget.controlBuilder,
                  )
              else if (detail != null)
                section(detail, record: record, edit: edit),
            ],
          ),
        );
      }

      body = Column(
        crossAxisAlignment: .start,
        children: [
          if (datasheet)
            _DatasheetHeader(columns: columns, selector: selector)
          else if (design.section(.header) case final s? when s.visible)
            Padding(
              padding: EdgeInsets.only(left: selector),
              child: section(s),
            ),
          Expanded(
            child: SizedBox(
              width: width,
              child: rowHeight <= 0
                  ? const SizedBox.shrink()
                  : GlidingScroll(
                      builder: (context, vertical) => ListView.builder(
                        controller: vertical,
                        itemExtent: rowHeight,
                        itemCount: records.count,
                        itemBuilder: (context, r) => recordAt(r),
                      ),
                    ),
            ),
          ),
          if (!datasheet)
            if (design.section(.footer) case final s? when s.visible)
              Padding(
                padding: EdgeInsets.only(left: selector),
                child: section(s),
              ),
        ],
      );
    }
    return ColoredBox(
      color: accessColor(-2147483636),
      child: GlidingScroll(
        builder: (context, horizontal) => SingleChildScrollView(
          controller: horizontal,
          scrollDirection: .horizontal,
          child: records == null
              ? body
              : LayoutBuilder(
                  builder: (context, constraints) => SizedBox(
                    width: width,
                    height: constraints.maxHeight,
                    child: body,
                  ),
                ),
        ),
      ),
    );
  }

  void _showPage(String tabControl, int page) =>
      setState(() => _pages[tabControl] = page);
}

/// Logical pixels of the strip that marks the current record.
const _selectorWidth = 14.0;

/// A datasheet column's width: its control's, within what a column needs.
double _columnWidth(FormControl c) => twips(c.width).clamp(48, 400);

/// The controls a datasheet shows as its columns: the detail's controls
/// that hold a value, top to bottom and left to right, as Access orders
/// them when no tab order is set.
List<FormControl> datasheetColumns(FormDesign design) {
  final found = <FormControl>[];
  void visit(FormControl c) {
    if (!c.visible) return;
    switch (c.type) {
      case .textBox || .comboBox || .listBox || .checkBox || .optionGroup:
        found.add(c);
      case .tabControl || .page:
        c.children.forEach(visit);
      default:
        break;
    }
  }

  design.section(.detail)?.controls.forEach(visit);
  return found..sort(
    (a, b) =>
        a.top != b.top ? a.top.compareTo(b.top) : a.left.compareTo(b.left),
  );
}

/// A datasheet column's title: its attached label's caption, else the
/// control's name.
String datasheetTitle(FormControl c) {
  final label = c.children.where((l) => l.type == .label).firstOrNull;
  return label == null || label.caption.isEmpty
      ? c.name
      : _withoutAccessKey(label.caption).replaceFirst(RegExp(r':\s*$'), '');
}

/// How [c] takes a new value of its field: null when it cannot.
ValueChanged<String?>? _editOf(
  FormControl c,
  bool Function(String field)? canEdit,
  void Function(String field, String? value)? onEdit,
) => switch (c.field) {
  final field? when c.enabled && !c.locked && (canEdit?.call(field) ?? false) =>
    (value) => onEdit?.call(field, value),
  _ => null,
};

/// [c] drawn with its record's [values]: by [controlBuilder] when it draws
/// it, else as the canvas does.
Widget _controlOf(
  FormControl c,
  FormSectionKind section,
  Map<String, String?> values,
  ValueChanged<String?>? edit,
  FormControlBuilder? controlBuilder,
) =>
    controlBuilder?.call(c, section, values, edit) ??
    FormControlView(
      control: c,
      value: switch (c.field) {
        final field? => values[field.toLowerCase()],
        null => null,
      },
      onEdit: edit,
    );

class const _RecordSelector({
  required final bool current,
  required final double height,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: _selectorWidth,
    height: height,
    decoration: BoxDecoration(
      color: accessColor(-2147483633),
      border: Border(
        right: BorderSide(color: accessColor(-2147483632)),
        bottom: BorderSide(color: accessColor(-2147483632)),
      ),
    ),
    child: current
        ? Icon(Icons.play_arrow, size: 12, color: accessColor(-2147483630))
        : null,
  );
}

class const _DatasheetHeader({
  required final List<FormControl> columns,
  required final double selector,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final line = BorderSide(color: accessColor(-2147483632));
    return Container(
      height: UiFont.of(context).scale(22),
      color: accessColor(-2147483633),
      child: Row(
        children: [
          SizedBox(width: selector),
          for (final c in columns)
            Container(
              width: _columnWidth(c),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                border: Border(right: line, bottom: line),
              ),
              child: Text(
                datasheetTitle(c),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

/// A datasheet cell: its control without the border and place the form
/// gives it, between the grid's lines.
class const _DatasheetCell({
  required final FormControl control,
  required final double width,
  required final double height,
  required final Map<String, String?> values,
  required final ValueChanged<String?>? onEdit,
  required final FormControlBuilder? controlBuilder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final line = BorderSide(color: accessColor(-2147483632));
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        border: Border(right: line, bottom: line),
      ),
      child: _controlOf(
        _cellControls[control] ??= FormControl.fromJson({
          ...control.toJson(),
          'borderStyle': 0,
          'backStyle': 0,
          'children': const <Object?>[],
        }),
        .detail,
        values,
        onEdit,
        controlBuilder,
      ),
    );
  }
}

/// Each datasheet column's control as its cells draw it, made once.
final _cellControls = Expando<FormControl>('datasheet cell');

class const _Section({
  required final FormSection section,
  required final double width,
  required final Map<String, String?> values,
  final bool Function(String field)? canEdit,
  final void Function(String field, String? value)? onEdit,
  required final Map<String, int> pages,
  required final void Function(String tabControl, int page) onPage,
  final FormControlBuilder? controlBuilder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // Tab pages and option groups hold their controls, which are placed on
    // the section like the others; a tab control shows its chosen page's.
    final placed = <FormControl>[];
    void place(FormControl c) {
      if (!c.visible) return;
      placed.add(c);
      switch (c.type) {
        case .tabControl:
          final tabPages = [
            for (final p in c.children)
              if (p.type == .page) p,
          ];
          final chosen = (pages[c.name] ?? 0).clamp(0, tabPages.length - 1);
          if (tabPages.isNotEmpty) tabPages[chosen].children.forEach(place);
        case .page:
          break;
        default:
          c.children.forEach(place);
      }
    }

    section.controls.forEach(place);
    return Container(
      width: width,
      height: twips(section.height),
      color: accessColor(section.backColor),
      child: Stack(
        children: [
          for (final c in placed)
            Positioned(
              left: twips(c.left),
              top: twips(c.top),
              width: math.max(1, twips(c.width)),
              height: math.max(1, twips(c.height)),
              child: c.type == .tabControl
                  ? _TabStrip(
                      control: c,
                      chosen: pages[c.name] ?? 0,
                      onPage: (page) => onPage(c.name, page),
                    )
                  : _controlOf(
                      c,
                      section.kind,
                      values,
                      _editOf(c, canEdit, onEdit),
                      controlBuilder,
                    ),
            ),
        ],
      ),
    );
  }
}

/// One control, drawn as Access draws it, with [value] when it is bound.
class const FormControlView({
  super.key,
  required final FormControl control,
  final String? value,

  /// Takes a new value of the field it is bound to; null when it cannot be
  /// changed.
  final ValueChanged<String?>? onEdit,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = control;
    final text = TextStyle(
      fontFamily: c.fontName.isEmpty ? null : c.fontName,
      fontSize: c.fontSize * 4 / 3,
      fontWeight: _weight(c.fontWeight),
      fontStyle: c.fontItalic ? FontStyle.italic : null,
      decoration: c.fontUnderline ? TextDecoration.underline : null,
      color: c.enabled ? accessColor(c.foreColor) : const Color(0xFF6D6D6D),
      height: 1.15,
    );
    final box = BoxDecoration(
      color: c.backStyle == 0 ? null : accessColor(c.backColor),
      border: c.borderStyle == 0
          ? null
          : Border.all(color: accessColor(c.borderColor)),
    );
    final valueText = value == null ? '' : '$value';
    return switch (c.type) {
      .label => Container(
        decoration: box,
        alignment: _alignment(c.textAlign, number: false),
        child: Text(
          _withoutAccessKey(c.caption),
          style: text,
          textAlign: _textAlign(c.textAlign),
          overflow: TextOverflow.clip,
        ),
      ),
      .textBox when onEdit != null => Container(
        decoration: box,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        alignment: Alignment.centerLeft,
        child: _FieldEditor(value: value, style: text, onEdit: onEdit!),
      ),
      .textBox || .listBox => Container(
        decoration: box,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        alignment: _alignment(
          c.textAlign,
          number: value != null && num.tryParse(value!) != null,
        ),
        child: Text(
          valueText,
          style: text,
          maxLines: c.type == .listBox ? null : 1,
          overflow: TextOverflow.clip,
        ),
      ),
      .comboBox => Container(
        decoration: box,
        padding: const EdgeInsets.only(left: 2),
        child: Row(
          children: [
            Expanded(
              child: Text(
                valueText,
                style: text,
                maxLines: 1,
                overflow: TextOverflow.clip,
              ),
            ),
            Icon(Icons.arrow_drop_down, size: text.fontSize, color: text.color),
          ],
        ),
      ),
      .checkBox || .optionButton => Align(
        alignment: Alignment.centerLeft,
        child: switch (onEdit) {
          final onEdit? when c.type == .checkBox => Semantics(
            checked: _isOn(value),
            child: InkWell(
              mouseCursor: WidgetStateMouseCursor.clickable,
              onTap: () => onEdit(_isOn(value) ? '0' : '1'),
              child: Icon(
                _isOn(value)
                    ? Icons.check_box_outlined
                    : Icons.check_box_outline_blank,
                size: math.min(16, twips(c.height)),
                color: text.color,
              ),
            ),
          ),
          _ => Icon(
            switch ((c.type, _isOn(value))) {
              (.checkBox, true) => Icons.check_box_outlined,
              (.checkBox, false) => Icons.check_box_outline_blank,
              (_, true) => Icons.radio_button_checked,
              (_, false) => Icons.radio_button_unchecked,
            },
            size: math.min(16, twips(c.height)),
            color: text.color,
          ),
        },
      ),
      .commandButton || .toggleButton => Container(
        decoration: BoxDecoration(
          color: accessColor(-2147483633),
          border: Border.all(color: accessColor(-2147483632)),
          borderRadius: BorderRadius.circular(2),
        ),
        alignment: Alignment.center,
        // A button with a picture shows it instead of its caption.
        child: switch (c.picture) {
          final picture? => _Picture(control: c, picture: picture),
          null => Text(
            _withoutAccessKey(c.caption),
            style: text,
            maxLines: 1,
            overflow: TextOverflow.clip,
          ),
        },
      ),
      .image => Container(
        decoration: box,
        child: switch (c.picture) {
          final picture? => _Picture(control: c, picture: picture),
          null => null,
        },
      ),
      .rectangle ||
      .optionGroup ||
      .subform ||
      .page => Container(decoration: box),
      .tabControl => DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: accessColor(-2147483632)),
        ),
      ),
      .line => CustomPaint(
        painter: _LinePainter(
          color: accessColor(c.borderColor),
          slant: c.lineSlant,
        ),
      ),
      .other => DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFA0A0A0)),
        ),
        child: Center(
          child: Text(
            c.name,
            style: text.copyWith(color: const Color(0xFF6D6D6D)),
          ),
        ),
      ),
    };
  }
}

/// The controls a form tab draws with what it reads: subforms, combo boxes
/// with their lists, and the values of expressions.
Widget? _hostControl({
  required FormTab tab,
  required FormDesign form,
  required FormControl control,
  required FormSectionKind section,
  required Map<String, String?> values,
  required ValueChanged<String?>? onEdit,
  required MacroRunner runner,

  /// The forms around a subform, by name in lower case: what its
  /// references to them read.
  Map<String, Map<String, String?>> outerForms = const {},
}) {
  final own = formControlValues(form, values);
  final forms = {...outerForms, form.name.toLowerCase(): own};
  if (control.events['OnClick'] case final handler?
      when control.type != .subform) {
    return Semantics(
      button: true,
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        onTap: () => runner.runEvent(form, control.name, 'OnClick', handler),
        child: FormControlView(control: control),
      ),
    );
  }
  if (control.type == .subform) {
    return _Subform(
      tab: tab,
      control: control,
      forms: forms,
      parentName: form.name,
      runner: runner,
    );
  }
  if (control.controlSource.startsWith('=')) {
    return _Computed(
      tabId: tab.id,
      control: control,
      sql: expressionQuery(
        control.controlSource.substring(1),
        form: form,
        values: own,
        overRecords: section != .detail,
        forms: forms,
      ),
    );
  }
  if (control.type == .comboBox || control.type == .listBox) {
    return _ComboBox(
      tabId: tab.id,
      control: control,
      value: switch (control.field) {
        final field? => values[field.toLowerCase()],
        null => null,
      },
      onEdit: onEdit,
      forms: forms,
    );
  }
  return null;
}

/// A control whose source is an expression, showing its value, or
/// `#Error` as Access does, with why in its tooltip.
class const _Computed({
  required final String tabId,
  required final FormControl control,
  required final String sql,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(subformRowsProvider((tabId: tabId, sql: sql)));
    return switch (rows) {
      AsyncData(value: final rows) => FormControlView(
        control: control,
        value: rows.rowCount == 0 || rows.isNull(0, 0)
            ? null
            : rows.format(0, 0),
      ),
      AsyncError(:final error) => Tooltip(
        message: '$error',
        child: FormControlView(control: control, value: '#Error'),
      ),
      _ => FormControlView(control: control),
    };
  }
}

/// A combo or list box: the text of the row its value is in, and the rows
/// to choose from when its field can be changed.
class const _ComboBox({
  required final String tabId,
  required final FormControl control,
  required final String? value,
  required final ValueChanged<String?>? onEdit,
  required final Map<String, Map<String, String?>> forms,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = control;
    final List<ComboRow> rows;
    if (c.rowSourceType.toLowerCase() == 'value list') {
      rows = valueListRows(c);
    } else if (rowSourceQuery(c, forms) case final sql?) {
      final read = ref.watch(subformRowsProvider((tabId: tabId, sql: sql)));
      rows = switch (read) {
        AsyncData(value: final table) => comboRows(c, table),
        _ => const [],
      };
    } else {
      rows = const [];
    }
    final shown = rows.where((r) => r.value == value).firstOrNull?.label;
    final view = FormControlView(control: c, value: shown ?? value);
    final edit = onEdit;
    if (edit == null || rows.isEmpty) return view;
    return Semantics(
      button: true,
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        onTap: () async {
          final picked = await showChoiceMenu<String?>(
            context,
            choices: [
              for (final r in rows) Choice(r.value, r.label, detail: r.detail),
            ],
            selected: value,
          );
          if (picked != null) edit(picked.value);
        },
        child: view,
      ),
    );
  }
}

/// A subform: the form its source object names, with the records whose
/// child fields equal the parent record's master fields; its controls,
/// events and navigation work as the form's do, on its own records.
class const _Subform({
  required final FormTab tab,
  required final FormControl control,

  /// The forms it is inside, its parent included, by name in lower case.
  required final Map<String, Map<String, String?>> forms,
  required final String parentName,
  required final MacroRunner runner,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = control.sourceObject;
    final name = source.toLowerCase().startsWith('form.')
        ? source.substring(5)
        : source;
    final frame = BoxDecoration(
      border: Border.all(color: accessColor(-2147483632)),
    );
    final design = ref.watch(
      formDesignProvider((profileId: tab.profile.id, form: name)),
    );
    final Widget body;
    switch (design) {
      case AsyncData(value: final child):
        final parentControls = forms[parentName.toLowerCase()] ?? const {};
        String unbracketed(String f) =>
            f.trim().replaceAll(RegExp(r'^\[|\]$'), '');
        final childFields = [
          for (final f in control.linkChildFields.split(';'))
            if (f.trim().isNotEmpty) unbracketed(f),
        ];
        final masterValues = [
          for (final f in control.linkMasterFields.split(';'))
            if (f.trim().isNotEmpty)
              parentControls[unbracketed(f).toLowerCase()],
        ];
        final sql = subformQuery(
          child,
          childFields: control.linkChildFields,
          masterValues: masterValues,
          forms: forms,
        );
        if (sql == null) {
          body = FormCanvas(design: child);
          break;
        }
        final key = (
          tabId: tab.id,
          form: child,
          sql: sql,
          links: FormLinks({
            for (final (i, f) in childFields.indexed)
              f.toLowerCase(): i < masterValues.length ? masterValues[i] : null,
          }),
        );
        final records = ref.watch(subformRecordsProvider(key));
        final notifier = ref.read(subformRecordsProvider(key).notifier);
        final ownRunner = runner.subform(
          () => ref.read(subformRecordsProvider(key).notifier),
          () => forms,
        );
        body = switch (records) {
          FormRecords(rows: null, :final error?) => _SubformError('$error'),
          FormRecords(rows: null) => const SizedBox.shrink(),
          _ => Column(
            crossAxisAlignment: .stretch,
            children: [
              if (records.error case final error?) _SubformError('$error'),
              Expanded(
                child: FormCanvas(
                  design: child,
                  values: records.values,
                  canEdit: records.canEdit,
                  onEdit: notifier.setValue,
                  onRecordEdit: (record, field, value) =>
                      notifier.setValue(field, value, record: record),
                  onSelect: (record) => selectRecord(notifier, records, record),
                  controlBuilder: (c, section, values, onEdit) => _hostControl(
                    tab: tab,
                    form: child,
                    control: c,
                    section: section,
                    values: values,
                    onEdit: onEdit,
                    runner: ownRunner,
                    outerForms: forms,
                  ),
                  records: formRecordList(child, records),
                ),
              ),
              if (child.navigationButtons)
                FormNavigationBar(
                  records: records,
                  notifier: notifier,
                  dense: true,
                ),
            ],
          ),
        };
      case AsyncError(:final error):
        body = _SubformError('$error');
      default:
        body = const SizedBox.shrink();
    }
    return DecoratedBox(
      decoration: frame,
      child: ClipRect(child: body),
    );
  }
}

/// The records a continuous form or a datasheet shows; null for a form of
/// one record at a time. A form that takes new records ends in an empty
/// one, which typing into starts a new record.
FormRecordList? formRecordList(FormDesign design, FormRecords records) =>
    design.view == .single || records.rows == null
    ? null
    : FormRecordList(
        count: records.count + (records.canAdd ? 1 : 0),
        valuesAt: (r) => r < records.count
            ? records.valuesAt(r)
            : records.newRecord ?? const {},
        current: records.newRecord != null ? records.count : records.current,
      );

/// Makes [record] the current one on a click in it; the empty record at
/// the end is not one to go to.
void selectRecord(FormRecordsEditor notifier, FormRecords records, int record) {
  if (record < records.count) notifier.goTo(record);
}

class const _SubformError(final String message) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(4),
    child: Alert(kind: .error, message: message, dense: true),
  );
}

/// Access' record navigation: first, previous, the record's number and
/// count, next, last, and new, save and delete where the form allows them.
/// A subform's is [dense].
class const FormNavigationBar({
  super.key,
  required final FormRecords records,
  required final FormRecordsEditor notifier,
  final bool dense = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final count = records.count;
    final adding = records.newRecord != null;
    final at = adding ? count : records.current;
    final iconSize = dense ? 14.0 : 18.0;
    Widget button(String tooltip, IconData icon, VoidCallback? onPressed) =>
        IconButton(
          tooltip: tooltip,
          iconSize: iconSize,
          visualDensity: VisualDensity.compact,
          padding: dense ? EdgeInsets.zero : null,
          constraints: dense
              ? BoxConstraints.tightFor(
                  width: UiFont.of(context).scale(22),
                  height: UiFont.of(context).scale(20),
                )
              : null,
          onPressed: onPressed,
          icon: Icon(icon),
        );
    final row = Row(
      children: [
        button(
          l.formFirstRecord,
          Icons.first_page,
          at > 0 ? notifier.first : null,
        ),
        button(
          l.formPreviousRecord,
          Icons.chevron_left,
          at > 0 ? notifier.previous : null,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            records.loading
                ? '…'
                : adding
                ? l.formNewRecordShown
                : l.formRecordOf(count == 0 ? 0 : at + 1, count),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        button(
          l.formNextRecord,
          Icons.chevron_right,
          at + 1 < count ? notifier.next : null,
        ),
        button(
          l.formLastRecord,
          Icons.last_page,
          at + 1 < count ? notifier.last : null,
        ),
        if (records.canAdd) ...[
          button(
            l.formNewRecord,
            Icons.add,
            adding && records.newRecord!.isEmpty
                ? null
                : () => unawaited(notifier.newRecord()),
          ),
          if (adding) ...[
            button(
              l.formSaveRecord,
              Icons.check,
              () => unawaited(notifier.saveRecord()),
            ),
            button(l.formCancelRecord, Icons.close, notifier.cancelNewRecord),
          ],
        ],
        if (records.canDelete && !adding && count > 0)
          button(
            l.formDeleteRecord,
            Icons.delete_outline,
            () => _confirmDelete(context, notifier, records.table!.name),
          ),
        if (records.readOnly case final reason?)
          Tooltip(
            message: l.formReadOnly(reason.name),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Icon(
                Icons.lock_outline,
                size: iconSize,
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ),
      ],
    );
    if (!dense) return PanelHeader(child: row);
    // A subform's, inside its frame, as Access draws it.
    return Container(
      height: UiFont.of(context).scale(22),
      color: accessColor(-2147483633),
      // A narrow subform cuts what does not fit, as Access does.
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.centerLeft,
          maxWidth: double.infinity,
          child: row,
        ),
      ),
    );
  }
}

Future<void> _confirmDelete(
  BuildContext context,
  FormRecordsEditor notifier,
  String table,
) {
  final l = context.l10n;
  return showDialog<void>(
    context: context,
    builder: (context) => ConfirmDialog(
      title: l.formDeleteRecordTitle(table),
      warning: l.formDeleteRecordWarning,
      confirmLabel: l.formDeleteRecord,
      onConfirm: () async {
        Navigator.of(context).pop();
        await notifier.deleteRecord();
      },
    ),
  );
}

/// A bound text box the user types into: the value is written when Enter
/// is pressed or the keyboard leaves it, as Access saves a field.
class const _FieldEditor({
  required final String? value,
  required final TextStyle style,
  required final ValueChanged<String?> onEdit,
}) extends StatefulWidget {
  @override
  State<_FieldEditor> createState() => _FieldEditorState();
}

class _FieldEditorState() extends State<_FieldEditor> {
  late final _controller = TextEditingController(text: widget.value ?? '');
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _commit();
    });
  }

  @override
  void didUpdateWidget(_FieldEditor old) {
    super.didUpdateWidget(old);
    // Another record, or the value as written: not while typing.
    if (widget.value != old.value) {
      _sent = null;
      if (!_focus.hasFocus) _controller.text = widget.value ?? '';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// The value last sent, until the field shows it: Enter and then the
  /// keyboard leaving send it once.
  String? _sent;

  void _commit() {
    final text = _controller.text;
    final value = text.isEmpty ? null : text;
    if (value == widget.value || value == _sent) return;
    _sent = value;
    widget.onEdit(value);
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    focusNode: _focus,
    style: widget.style,
    decoration: const InputDecoration.collapsed(hintText: ''),
    onSubmitted: (_) => _commit(),
  );
}

/// A tab control's tabs: a click shows a page's controls.
class const _TabStrip({
  required final FormControl control,
  required final int chosen,
  required final ValueChanged<int> onPage,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = control;
    final style = TextStyle(
      fontFamily: c.fontName.isEmpty ? null : c.fontName,
      fontSize: c.fontSize * 4 / 3,
      fontWeight: _weight(c.fontWeight),
      color: accessColor(c.foreColor),
      height: 1.15,
    );
    final pages = [
      for (final p in control.children)
        if (p.type == .page) p,
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: accessColor(-2147483632)),
      ),
      child: Align(
        alignment: Alignment.topLeft,
        // Tabs that do not fit go on another row, as Access' MultiRow.
        child: Wrap(
          children: [
            for (final (i, p) in pages.indexed)
              Semantics(
                button: true,
                selected: i == chosen,
                child: InkWell(
                  mouseCursor: WidgetStateMouseCursor.clickable,
                  onTap: () => onPage(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    color: i == chosen
                        ? accessColor(-2147483643)
                        : accessColor(-2147483633),
                    child: Text(
                      _withoutAccessKey(p.caption.isEmpty ? p.name : p.caption),
                      style: style,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A control's picture, sized as its SizeMode says and placed as its
/// PictureAlignment says; a button's is never stretched.
class const _Picture({
  required final FormControl control,
  required final Uint8List picture,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = control;
    final button = c.type != .image;
    return ClipRect(
      child: Image.memory(
        picture,
        gaplessPlayback: true,
        fit: button
            ? BoxFit.scaleDown
            : switch (c.sizeMode) {
                1 => BoxFit.fill,
                3 => BoxFit.contain,
                _ => BoxFit.none,
              },
        alignment: button
            ? Alignment.center
            : switch (c.pictureAlignment) {
                0 => Alignment.topLeft,
                1 => Alignment.topRight,
                3 => Alignment.bottomLeft,
                4 => Alignment.bottomRight,
                _ => Alignment.center,
              },
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}

class const _LinePainter({
  required final Color color,
  required final bool slant,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    if (slant) {
      canvas.drawLine(Offset(size.width, 0), Offset(0, size.height), paint);
    } else {
      canvas.drawLine(Offset.zero, Offset(size.width, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.color != color || old.slant != slant;
}

/// An Access colour: 0x00BBGGRR, or a Windows system colour by its index,
/// negative; system colours as Windows 10 shows them.
Color accessColor(int value) {
  if (value < 0) {
    return Color(0xFF000000 | (_systemColors[value & 0xFF] ?? 0xF0F0F0));
  }
  final r = value & 0xFF;
  final g = (value >> 8) & 0xFF;
  final b = (value >> 16) & 0xFF;
  return Color.fromARGB(0xFF, r, g, b);
}

/// Windows 10's colours of the system colour indexes, as 0xRRGGBB.
const _systemColors = {
  0: 0xC8C8C8, // scroll bar
  1: 0x000000, // desktop
  2: 0x99B4D1, // active caption
  3: 0xBFCDDB, // inactive caption
  4: 0xF0F0F0, // menu
  5: 0xFFFFFF, // window
  6: 0x646464, // window frame
  7: 0x000000, // menu text
  8: 0x000000, // window text
  9: 0x000000, // caption text
  10: 0xB4B4B4, // active border
  11: 0xF4F7FC, // inactive border
  12: 0xABABAB, // application workspace
  13: 0x0078D7, // highlight
  14: 0xFFFFFF, // highlight text
  15: 0xF0F0F0, // button face
  16: 0xA0A0A0, // button shadow
  17: 0x6D6D6D, // grey text
  18: 0x000000, // button text
  19: 0x000000, // inactive caption text
  20: 0xFFFFFF, // button highlight
  21: 0x696969, // 3D dark shadow
  22: 0xE3E3E3, // 3D light
  23: 0x000000, // tooltip text
  24: 0xFFFFE1, // tooltip background
};

FontWeight _weight(int weight) =>
    FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)];

TextAlign _textAlign(int align) => switch (align) {
  2 => TextAlign.center,
  3 => TextAlign.right,
  _ => TextAlign.left,
};

/// General alignment (0) puts numbers on the right and the rest on the
/// left.
Alignment _alignment(int align, {required bool number}) => switch (align) {
  1 => Alignment.centerLeft,
  2 => Alignment.center,
  3 => Alignment.centerRight,
  _ => number ? Alignment.centerRight : Alignment.centerLeft,
};

bool _isOn(Object? value) => switch (value) {
  num n => n != 0,
  String s => s != '0' && s.isNotEmpty,
  _ => false,
};

/// A caption without the `&` that marks its access key; `&&` is an `&`.
String _withoutAccessKey(String caption) =>
    caption.replaceAllMapped(RegExp('&(&?)'), (m) => m[1]!.isEmpty ? '' : '&');
