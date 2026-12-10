import 'dart:isolate';

/// How bad a [LogRecord] is.
enum LogLevel() {
  info,
  warning,
  error,
}

/// A value a [LogRecord] may carry beside its message: a number, a flag, an
/// enum's name or a duration, never free text, so that nothing a user typed
/// or a database returned gets into the log
/// (`docs/architecture/007-diagnostics.md#privacy`).
extension type const LogValue._(String text) {
  new number(int value) : this._('$value');

  new flag(bool value) : this._('$value');

  new name(Enum value) : this._(value.name);

  new duration(Duration value) : this._('${value.inMilliseconds}ms');
}

/// One entry of the log. Only strings, numbers and enums, so that it can
/// be sent to the isolate that writes the file.
final class const LogRecord(
  /// UTC.
  final DateTime time,
  final LogLevel level,
  final String message,
  final Map<String, LogValue> fields, {

  /// The type of the error, never its text.
  final String? errorType,
  final String? stack,
});

/// The log of the app and of every isolate it starts.
///
/// Static rather than a provider: drivers and their isolates log too, and
/// they have no provider container.
abstract final class Log() {
  /// Where records go; null drops them, as in tests that do not set it.
  static void Function(LogRecord record)? sink;

  static DateTime Function() clock = DateTime.now;

  /// [message] is a string literal; anything that varies goes into
  /// [fields] (a rule test checks every call).
  static void info(String message, [Map<String, LogValue> fields = const {}]) =>
      _add(.info, message, fields);

  /// [error] is logged by its type and [stack] only.
  static void warning(
    String message, {
    Object? error,
    StackTrace? stack,
    Map<String, LogValue> fields = const {},
  }) => _add(.warning, message, fields, error: error, stack: stack);

  /// [error] is logged by its type and [stack] only: its text can quote a
  /// row, a host or a query.
  static void error(
    String message,
    Object error,
    StackTrace stack, {
    Map<String, LogValue> fields = const {},
  }) => _add(.error, message, fields, error: error, stack: stack);

  /// In the isolate that writes the log: records sent to the returned port
  /// reach [sink]. Pass it to [forwardTo] in an isolate this one starts.
  static SendPort listenToIsolates() => _isolates ??= (ReceivePort(
    'log',
  )..listen((record) => sink?.call(record as LogRecord))).sendPort;

  static SendPort? _isolates;

  /// The port from [listenToIsolates], if this isolate listens.
  static SendPort? get isolatePort => _isolates;

  /// In a started isolate: its records go to [port], from
  /// [listenToIsolates]; a null [port] drops them.
  static void forwardTo(SendPort? port) {
    sink = port?.send;
  }

  static void _add(
    LogLevel level,
    String message,
    Map<String, LogValue> fields, {
    Object? error,
    StackTrace? stack,
  }) {
    final write = sink;
    if (write == null) return;
    write(
      LogRecord(
        clock().toUtc(),
        level,
        message,
        fields,
        errorType: error?.runtimeType.toString(),
        stack: stack?.toString(),
      ),
    );
  }
}
