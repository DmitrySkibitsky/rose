import 'package:flutter/animation.dart';

/// How something that changed place shows where it went: the grid's
/// columns and the workspace's tabs flash the same way, in the accent.
abstract final class MoveFlash() {
  static const duration = Duration(seconds: 2);

  /// The accent's opacity over the background at full strength.
  static const fillOpacity = 0.3;

  /// Part of [duration] the flash stays full before it fades out.
  static const _hold = 0.6;

  /// The flash's strength, from 1 down to 0, at [t] (0 to 1) of
  /// [duration].
  static double strength(double t) =>
      t < _hold ? 1 : 1 - Curves.easeOut.transform((t - _hold) / (1 - _hold));
}

/// Columns of the grid flashing, and how strongly (0 to 1).
typedef ColumnFlash = ({Set<int> columns, double strength});
