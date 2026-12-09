import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The time when something happens, such as a query run or a data source
/// used; tests give a clock of their own instead of waiting for it.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);
