import 'connection_profile.dart';
import 'mariadb/mariadb_splitter.dart';
import 'postgres/pg_splitter.dart';
import 'sqlite/sql_splitter.dart';

/// The statements of [sql], by [driver]'s rules for strings, comments and
/// delimiters.
List<StatementRange> splitStatements(DriverKind driver, String sql) =>
    switch (driver) {
      .sqlite || .access => splitSqliteStatements(sql),
      .postgres => splitPostgresStatements(sql),
      .mariadb => splitMariaDbStatements(sql),
    };
