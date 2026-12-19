import 'dart:math';

import 'package:meta/meta.dart';

import 'chip.dart';

@immutable
class Board {
  static const sizes = [3, 4, 5];

  final int size;

  /// Row-major tile labels. Zero denotes the empty square.
  final List<int> tiles;
  final List<Chip> chips;
  final Point<int> blank;

  const Board._(this.size, this.tiles, this.chips, this.blank);

  factory Board.createNormal(int size) {
    if (!sizes.contains(size)) throw ArgumentError.value(size, 'size');
    return Board.fromTiles(
      size,
      List.generate(size * size, (i) => (i + 1) % (size * size)),
    );
  }

  factory Board.fromTiles(int size, List<int> tiles) {
    if (!sizes.contains(size) || tiles.length != size * size) {
      throw const FormatException('Invalid board size');
    }
    final positions = List.filled(tiles.length, -1);
    var parity = 0;
    for (final (index, label) in tiles.indexed) {
      if (label < 0 || label >= tiles.length || positions[label] != -1) {
        throw const FormatException('Invalid or repeated tile');
      }
      positions[label] = index;
      if (label == 0) continue;
      for (var i = 0; i < index; i++) {
        if (tiles[i] > label) parity++;
      }
    }
    // On an even-width board each vertical slide also changes inversion parity.
    if (size.isEven) parity += size - 1 - positions[0] ~/ size;
    if (parity.isOdd) throw const FormatException('Unreachable board');
    Point<int> point(int index) => Point(index % size, index ~/ size);
    return Board._(
      size,
      List.unmodifiable(tiles),
      List.unmodifiable([
        for (var n = 0; n < tiles.length - 1; n++)
          Chip(n, point(n), point(positions[n + 1])),
      ]),
      point(positions[0]),
    );
  }

  bool isSolved() => chips.every((c) => c.currentPoint == c.targetPoint);

  bool contains(Point<int> p) =>
      p.x >= 0 && p.x < size && p.y >= 0 && p.y < size;

  Point<int> destination(Point<int> point) {
    if (!contains(point) || (point.x != blank.x && point.y != blank.y)) {
      return point;
    }
    return point + Point((blank.x - point.x).sign, (blank.y - point.y).sign);
  }

  /// Chips in sliding order, from the touched tile to the blank.
  Iterable<Chip> slidingChips(Point<int> point) sync* {
    final delta = destination(point) - point;
    if (delta == const Point<int>(0, 0)) return;
    for (var p = point; p != blank; p += delta) {
      yield chips[tiles[p.y * size + p.x] - 1];
    }
  }
}
