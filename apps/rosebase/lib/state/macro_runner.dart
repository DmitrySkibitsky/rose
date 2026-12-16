// The events of a form, run as Access runs them when they are macros
// (docs/architecture/008-access.md#running-macros). VBA is not run.

import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../drivers/database_connection.dart';
import '../drivers/form_design.dart';
import '../drivers/macro.dart';
import '../drivers/query_all.dart';
import 'form_records.dart';
import 'schema_providers.dart';
import 'workspace.dart';

/// What the app is told while a macro runs: a message box, and a notice of
/// what it does not do.
abstract interface class MacroHost() {
  Future<void> messageBox(String message, {String title});

  /// Asks before [sql], which changes rows of the file, runs; whether it
  /// may.
  Future<bool> confirmChange(String sql);

  void notRun(MacroNotRun what);
}

/// What a form event or macro asks that is not done here.
sealed class const MacroNotRun();

/// The event is VBA: `[Event Procedure]`, or a call to a function of the
/// database's modules. [procedure] is what it runs, in [module], or in one
/// of the standard modules for null.
final class const VbaNotRun(
  final String handler, {
  final String? module,
  final String? procedure,
}) extends MacroNotRun;

/// A macro action the runner does not carry out.
final class const ActionNotRun(final String action) extends MacroNotRun;

/// A macro that is not in the file, a condition that could not be read, or
/// a statement the file refused.
final class const MacroFailed(final String message) extends MacroNotRun;

/// Reads providers: the runner works for the widget that asks, with its
/// ref.
typedef ProviderReader = T Function<T>(ProviderListenable<T> provider);

/// Runs the events of form tab [tabId], or of one of its subforms.
class MacroRunner(
  final ProviderReader read,
  final String tabId,
  final MacroHost host, {

  /// The records of the subform whose events it runs; null for the form's.
  final FormRecordsEditor Function()? records,

  /// Values of the controls of the forms around a subform, by form name and
  /// then control name, in lower case.
  final Map<String, Map<String, String?>> Function()? outerForms,
}) {
  /// A runner of the events of a subform of this runner's form, with
  /// [records], inside [outerForms].
  MacroRunner subform(
    FormRecordsEditor Function() records,
    Map<String, Map<String, String?>> Function() outerForms,
  ) => MacroRunner(read, tabId, host, records: records, outerForms: outerForms);

  var _stopped = false;
  var _depth = 0;

  /// Whether a change is confirmed first; `SetWarnings` turns it off, as
  /// in Access.
  var _warnings = true;

  FormTab get _tab =>
      read(workspaceProvider).tabs
          .whereType<FormTab>()
          .firstWhere((t) => t.id == tabId);

  FormRecordsEditor get _records =>
      records?.call() ?? read(formRecordsProvider(tabId).notifier);

  /// Runs [handler], the value of event [event] of [control] (null for the
  /// form itself) of [design]: a macro's name, `[Embedded Macro]`,
  /// `[Event Procedure]` or `=Function()`. [quiet] events, such as a form's
  /// opening, say nothing of VBA they do not run.
  Future<void> runEvent(
    FormDesign design,
    String? control,
    String event,
    String handler, {
    bool quiet = false,
  }) async {
    _stopped = false;
    // Access turns warnings on again once a macro ends.
    _warnings = true;
    final value = handler.trim();
    if (value.isEmpty) return;
    if (value == '[Event Procedure]' || value.startsWith('=')) {
      if (!quiet) {
        host.notRun(
          value.startsWith('=')
              ? VbaNotRun(value, procedure: vbaFunctionOf(value))
              : VbaNotRun(
                  value,
                  module: VbaModule.ofForm(design.name),
                  procedure: vbaEventProcedure(control, event),
                ),
        );
      }
      return;
    }
    if (value == '[Embedded Macro]') {
      final macro = design.macros['${control ?? ''}.$event'.toLowerCase()];
      if (macro == null) {
        if (!quiet) host.notRun(MacroFailed('$control.$event'));
        return;
      }
      await _run(design, macro.body() ?? const []);
      return;
    }
    await _runNamed(design, value);
  }

  /// Runs named macro [name], or `Macro.Submacro`.
  Future<void> _runNamed(FormDesign design, String name) async {
    final dot = name.indexOf('.');
    final macroName = dot < 0 ? name : name.substring(0, dot);
    final submacro = dot < 0 ? null : name.substring(dot + 1);
    final reader = await read(schemaReaderProvider(_tab.profile.id).future);
    final macro = await reader.macro(macroName);
    final body = macro?.body(submacro);
    if (body == null) {
      host.notRun(MacroFailed(name));
      return;
    }
    await _run(design, body);
  }

  Future<void> _run(FormDesign design, List<MacroStatement> statements) async {
    // A macro that runs itself stops, as Access stops it, after a while.
    if (++_depth > 20) {
      _depth--;
      return;
    }
    try {
      for (final statement in statements) {
        if (_stopped) return;
        switch (statement) {
          case MacroAction():
            await _action(design, statement);
          case MacroIf(:final branches):
            for (final b in branches) {
              final condition = b.condition;
              if (condition == null || await _holds(design, condition)) {
                await _run(design, b.body);
                break;
              }
            }
          case MacroComment() || MacroSubmacro():
            break;
          case MacroUnknown(:final name):
            host.notRun(ActionNotRun(name));
        }
      }
    } finally {
      _depth--;
    }
  }

  /// The forms a condition or filter may refer to: this one by its current
  /// record, and those around a subform.
  Map<String, Map<String, String?>> _forms(FormDesign design) => {
    ...?outerForms?.call(),
    design.name.toLowerCase(): _records.controlValues(),
  };

  /// Whether Access expression [condition] holds on the current record.
  Future<bool> _holds(FormDesign design, String condition) async {
    final value = await _value(design, condition);
    return switch (value) {
      null => false,
      final v => (num.tryParse(v) ?? (v.toLowerCase() == 'true' ? 1 : 0)) != 0,
    };
  }

  /// The value of Access expression [expression] on the current record.
  Future<String?> _value(FormDesign design, String expression) async {
    final text = expression.startsWith('=')
        ? expression.substring(1)
        : expression;
    try {
      final rows = await _records.read(
        expressionQuery(
          text,
          form: design,
          values: _records.controlValues(),
          overRecords: false,
          forms: _forms(design),
        ),
      );
      return rows.rowCount == 0 || rows.isNull(0, 0) ? null : rows.format(0, 0);
    } on SqlException catch (e) {
      host.notRun(MacroFailed(e.message));
      _stopped = true;
      return null;
    }
  }

  Future<void> _action(FormDesign design, MacroAction action) async {
    String? arg(String name) {
      final value = action.arguments[name]?.trim();
      return value == null || value.isEmpty ? null : value;
    }

    final workspace = read(workspaceProvider.notifier);
    switch (action.name) {
      case 'OpenForm':
        final form = arg('FormName');
        if (form == null) return;
        final where = arg('WhereCondition');
        final filter = where == null
            ? null
            : withFormReferences(where, _forms(design));
        final opened = workspace.openForm(_tab.profile, form, filter: filter);
        // A form open already takes the new condition.
        if (opened.filter != filter && filter != null) {
          await read(formRecordsProvider(opened.id).notifier)
              .applyFilter(filter);
        }
      case 'CloseWindow' || 'Close':
        final name = arg('ObjectName');
        final type = arg('ObjectType');
        final FormTab? target = name == null
            ? _tab
            : type == null || type == 'Form'
            ? read(workspaceProvider).tabs
                  .whereType<FormTab>()
                  .where(
                    (t) =>
                        t.profile.id == _tab.profile.id &&
                        t.form.toLowerCase() == name.toLowerCase(),
                  )
                  .firstOrNull
            : null;
        if (target != null) workspace.close(target.id);
        if (target?.id == tabId) _stopped = true;
      case 'GoToRecord':
        switch (arg('Record') ?? 'Next') {
          case 'Previous':
            _records.previous();
          case 'Next':
            _records.next();
          case 'First':
            _records.first();
          case 'Last':
            _records.last();
          case 'Go To':
            final offset = int.tryParse(arg('Offset') ?? '');
            if (offset != null) _records.goTo(offset - 1);
          default:
            host.notRun(ActionNotRun('GoToRecord ${arg('Record')}'));
        }
      case 'ApplyFilter' || 'SetFilter':
        await _records.applyFilter(
          arg('WhereCondition'),
          forms: _forms(design),
        );
      case 'ShowAllRecords' || 'RemoveFilterSort':
        await _records.applyFilter(null);
      case 'Requery' || 'Refresh' || 'RefreshRecord':
        await _records.requery();
      case 'MessageBox':
        var message = arg('Message') ?? '';
        if (message.startsWith('=')) {
          message = await _value(design, message) ?? '';
        }
        await host.messageBox(message, title: arg('Title') ?? '');
      case 'RunMacro':
        final name = arg('MacroName');
        if (name != null) await _runNamed(design, name);
      case 'StopMacro' || 'StopAllMacros':
        _stopped = true;
      case 'OpenTable':
        if (arg('TableName') case final table?) {
          workspace.openTable(_tab.profile, table);
        }
      case 'OpenQuery':
        if (arg('QueryName') case final query?) {
          final reader = await read(
            schemaReaderProvider(_tab.profile.id).future,
          );
          // An action query runs; one that selects shows its rows.
          if (await reader.routineSource(query) case final sql?) {
            await _change(sql, run: 'EXECUTE [$query]');
          } else {
            workspace.openTable(_tab.profile, query);
          }
        }
      case 'RunSQL':
        if (arg('SQLStatement') case final sql?) await _change(sql);
      case 'SetWarnings':
        _warnings = arg('WarningsOn') != 'No';
      // Of the screen, the keyboard or warnings: nothing to do here.
      case 'Beep' ||
          'Echo' ||
          'Hourglass' ||
          'DisplayHourglassPointer' ||
          'GoToControl' ||
          'CancelEvent' ||
          'Maximize' ||
          'Minimize' ||
          'MaximizeWindow' ||
          'MinimizeWindow' ||
          'Restore' ||
          'RestoreWindow' ||
          'RepaintObject' ||
          'SelectObject' ||
          'SetLocalVar' ||
          'SetTempVar' ||
          'RemoveTempVar' ||
          'RemoveAllTempVars' ||
          'OnError' ||
          'ClearMacroError':
        break;
      default:
        host.notRun(ActionNotRun(action.name));
    }
  }

  /// Runs [sql] (or [run], the statement that runs it) over the form's
  /// connection, once confirmed: a refusal stops the macro, as Access.
  Future<void> _change(String sql, {String? run}) async {
    if (_warnings && !await host.confirmChange(sql)) {
      _stopped = true;
      return;
    }
    try {
      await _records.use((c) => queryAll(c, run ?? sql));
    } on FormClosed {
      _stopped = true;
    } on SqlException catch (e) {
      host.notRun(MacroFailed(e.message));
      _stopped = true;
    }
  }
}

/// Procedure of the VBA behind event [event] (such as `OnClick`) of
/// [control], or of the form itself for null: Access names it
/// `Control_Click`, `Form_Load`, with what a VBA name cannot hold as `_`.
String vbaEventProcedure(String? control, String event) {
  final name = control == null
      ? 'Form'
      : control.replaceAll(RegExp(r'[^A-Za-z0-9_]'), '_');
  final on = event.startsWith('On') ? event.substring(2) : event;
  return '${name}_$on';
}

/// The function an event's `=Function(…)` calls.
String? vbaFunctionOf(String handler) =>
    RegExp(r'^=\s*([A-Za-z_][A-Za-z0-9_]*)\s*\(').firstMatch(handler)?[1];
