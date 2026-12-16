// Access' domain functions (DLookup, DCount, …) and references to the
// controls of open forms, as functions of the copy
// (docs/architecture/008-access.md#domain-functions-and-forms).

import 'dart:convert';

import 'package:sqlite3/sqlite3.dart';

import '../database_connection.dart';
import 'access_sql.dart';

/// A domain function: the aggregate it applies to its expression over the
/// domain's rows, or none for DLookup, which takes the first row's value.
enum DomainFunction(final String? aggregate) {
  dlookup(null),
  dcount('Count'),
  dsum('Sum'),
  davg('Avg'),
  dmin('Min'),
  dmax('Max'),
  dfirst('First'),
  dlast('Last'),
  dstdev('StDev'),
  dstdevp('StDevP'),
  dvar('Var'),
  dvarp('VarP');

  String get sqlName => 'acc_$name';

  static final byName = values.asNameMap();
}

/// The SQLite function that reads a control of an open form.
const formValueFunction = 'acc_form';

/// The SQLite function that reads a declared parameter of a query.
const parameterFunction = 'acc_param';

/// Registers the domain functions on [db], which run their query on it,
/// and the functions that read and set the values of open forms.
void registerDomainFunctions(Database db) {
  final statements = <String, PreparedStatement>{};
  for (final f in DomainFunction.values) {
    db.createFunction(
      functionName: f.sqlName,
      function: (args) {
        if (args.length < 2 || args.length > 3) {
          throw DomainError(
            '${f.name} takes an expression, a domain and a criteria',
          );
        }
        final expression = '${args[0]}';
        final domain = '${args[1]}'.trim();
        final criteria = args.length > 2 && args[2] != null
            ? '${args[2]}'
            : null;
        final table = domain.startsWith('[') ? domain : '[$domain]';
        final access = [
          'SELECT ',
          switch (f.aggregate) {
            final aggregate? => '$aggregate($expression)',
            null => '($expression)',
          },
          ' FROM $table',
          if (criteria != null && criteria.trim().isNotEmpty)
            ' WHERE ($criteria)',
        ].join();
        PreparedStatement prepare() {
          try {
            return db.prepare(translateAccessSql(access));
          } on SqlException catch (e) {
            throw DomainError('${f.name}: ${e.message}');
          }
        }

        ResultSet rows;
        try {
          rows = (statements[access] ??= prepare()).select();
        } on SqliteException {
          // The copy dropped a table the statement read: prepared again,
          // it reads the new copy.
          statements.remove(access)?.close();
          rows = (statements[access] = prepare()).select();
        }
        if (rows.isEmpty) return null;
        return rows.first.values.first;
      },
      directOnly: false,
    );
  }

  db.createFunction(
    functionName: parameterFunction,
    argumentCount: const AllowedArgumentCount(1),
    // Access asks for a parameter's value; nothing asks here, and it is
    // Null.
    function: (args) => null,
    directOnly: false,
  );

  var forms = <String, Map<String, Object?>>{};
  db.createFunction(
    functionName: formValueFunction,
    argumentCount: const AllowedArgumentCount(2),
    // A form that is not open, or a control it does not have, is Null,
    // where Access would ask for the value.
    function: (args) =>
        forms['${args[0]}'.toLowerCase()]?['${args[1]}'.toLowerCase()],
    directOnly: false,
  );
  db.createFunction(
    functionName: 'acc_set_forms',
    argumentCount: const AllowedArgumentCount(1),
    function: (args) {
      final decoded = jsonDecode('${args[0]}') as Map<String, Object?>;
      forms = {
        for (final MapEntry(:key, :value) in decoded.entries)
          key.toLowerCase(): {
            for (final MapEntry(:key, :value)
                in (value! as Map<String, Object?>).entries)
              key.toLowerCase(): value,
          },
      };
      return null;
    },
  );
}

/// Why a domain function could not run, as SQLite reports it for the
/// statement that called it.
final class const DomainError(final String message) implements Exception {
  @override
  String toString() => message;
}
