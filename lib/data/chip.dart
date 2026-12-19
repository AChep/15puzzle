import 'dart:math';

import 'package:meta/meta.dart';

@immutable
class Chip {
  const Chip(this.number, this.targetPoint, this.currentPoint);

  /// Stable, zero-based tile identifier.
  final int number;
  final Point<int> targetPoint;
  final Point<int> currentPoint;
}
