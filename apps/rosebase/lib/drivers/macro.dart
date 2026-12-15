// A macro as a data source stores it, in terms any driver can give: its
// statements (docs/architecture/008-access.md#macros).

/// A statement of a macro.
sealed class const MacroStatement() {
  static MacroStatement fromJson(
    Map<String, Object?> json,
  ) => switch (json['kind']) {
    'action' => MacroAction(json['name']! as String, {
      for (final MapEntry(:key, :value)
          in (json['arguments']! as Map<String, Object?>).entries)
        key: value! as String,
    }),
    'if' => MacroIf([
      for (final b
          in (json['branches']! as List<Object?>).cast<Map<String, Object?>>())
        (condition: b['condition'] as String?, body: _statements(b['body'])),
    ]),
    'comment' => MacroComment(json['text']! as String),
    'submacro' => MacroSubmacro(
      json['name']! as String,
      _statements(json['body']),
    ),
    _ => MacroUnknown(json['name'] as String? ?? ''),
  };

  Map<String, Object?> toJson();
}

/// An action, such as `OpenForm`, with its arguments by name (`FormName`).
final class const MacroAction(
  final String name,
  final Map<String, String> arguments,
) extends MacroStatement {
  @override
  Map<String, Object?> toJson() => {
    'kind': 'action',
    'name': name,
    'arguments': arguments,
  };

  @override
  bool operator ==(Object other) =>
      other is MacroAction &&
      other.name == name &&
      other.arguments.length == arguments.length &&
      other.arguments.entries.every((e) => arguments[e.key] == e.value);

  @override
  int get hashCode =>
      Object.hash(name, Object.hashAllUnordered(arguments.keys));

  @override
  String toString() => '$name$arguments';
}

/// `If … ElseIf … Else`: the body of the first branch whose condition, an
/// expression, holds; a null condition is the `Else`.
final class const MacroIf(
  final List<({String? condition, List<MacroStatement> body})> branches,
) extends MacroStatement {
  @override
  Map<String, Object?> toJson() => {
    'kind': 'if',
    'branches': [
      for (final b in branches)
        {
          'condition': b.condition,
          'body': [for (final s in b.body) s.toJson()],
        },
    ],
  };
}

final class const MacroComment(final String text) extends MacroStatement {
  @override
  Map<String, Object?> toJson() => {'kind': 'comment', 'text': text};
}

/// A named part of a macro, run on its own as `Macro.Submacro`; a macro
/// run from its start stops at its first submacro.
final class const MacroSubmacro(
  final String name,
  final List<MacroStatement> body,
) extends MacroStatement {
  @override
  Map<String, Object?> toJson() => {
    'kind': 'submacro',
    'name': name,
    'body': [for (final s in body) s.toJson()],
  };
}

/// A statement the reader keeps by its name only, such as a `Group` it
/// does not know or an action without a known number.
final class const MacroUnknown(final String name) extends MacroStatement {
  @override
  Map<String, Object?> toJson() => {'kind': 'unknown', 'name': name};
}

/// A named macro, or one embedded in a form's event.
final class const Macro(
  final String name,
  final List<MacroStatement> statements,
) {
  static Macro fromJson(Map<String, Object?> json) =>
      Macro(json['name']! as String, _statements(json['statements']));

  Map<String, Object?> toJson() => {
    'name': name,
    'statements': [for (final s in statements) s.toJson()],
  };

  /// The statements a run starts with: of submacro [submacro], or the
  /// macro's own up to its first submacro.
  List<MacroStatement>? body([String? submacro]) {
    if (submacro == null) {
      return statements.takeWhile((s) => s is! MacroSubmacro).toList();
    }
    for (final s in statements) {
      if (s is MacroSubmacro &&
          s.name.toLowerCase() == submacro.toLowerCase()) {
        return s.body;
      }
    }
    return null;
  }
}

List<MacroStatement> _statements(Object? json) => [
  for (final s in json as List<Object?>? ?? const [])
    MacroStatement.fromJson(s! as Map<String, Object?>),
];
