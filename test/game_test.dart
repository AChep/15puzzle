import 'dart:math';

import 'package:fifteenpuzzle/data/board.dart';
import 'package:fifteenpuzzle/domain/game.dart';
import 'package:fifteenpuzzle/domain/starting_positions.dart';
import 'package:flutter_test/flutter_test.dart';

void checkLayout(int size, List<int> tiles) {
  expect(tiles, unorderedEquals(List.generate(size * size, (i) => i)));
  var inversions = 0;
  for (var i = 0; i < tiles.length; i++) {
    for (final other in tiles.skip(i + 1)) {
      if (other != 0 && other < tiles[i]) inversions++;
    }
  }
  final blankRow = tiles.indexOf(0) ~/ size;
  if (size.isEven) inversions += size - 1 - blankRow;
  expect(inversions.isEven, isTrue, reason: 'Unreachable layout $tiles');
}

void main() {
  final game = Game(random: Random(42));
  test('seeded starts are repeatable and invalid inputs are safe', () {
    final start = Board.createNormal(4);
    expect(
      Game(random: Random(3)).start(start).tiles,
      Game(random: Random(3)).start(start).tiles,
    );
    expect(() => start.chips.clear(), throwsUnsupportedError);
    expect(() => start.tiles.clear(), throwsUnsupportedError);
    for (final point in [start.blank, const Point(-1, 3), const Point(3, 4)]) {
      expect(game.tap(start, point: point), same(start));
    }
    expect(
      () => Board.fromTiles(3, [2, 1, 3, 4, 5, 6, 7, 8, 0]),
      throwsFormatException,
    );
    expect(
      () => Board.fromTiles(3, [1, 1, 3, 4, 5, 6, 7, 8, 0]),
      throwsFormatException,
    );
  });
  final layouts = {
    3: startingPositions3X3,
    4: startingPositions4X4,
    5: startingPositions5X5,
  };
  for (final size in layouts.keys) {
    test('size $size presets and shuffles are solvable permutations', () {
      final presets = layouts[size] as List<List<int>>;
      expect(presets.length, [2, 9, 25][size - 3]);
      for (final preset in presets) {
        checkLayout(size, preset);
      }
      final start = Board.createNormal(size);
      for (var trial = 0; trial < 20; trial++) {
        final board = game.shuffle(game.hardest(start));
        final tiles = List.filled(size * size, -1);
        int index(Point<int> p) => p.y * size + p.x;
        tiles[index(board.blank)] = 0;
        for (final chip in board.chips) {
          tiles[index(chip.currentPoint)] = chip.number + 1;
        }
        checkLayout(size, tiles);
      }
      expect(start.isSolved(), isTrue);
    });

    test('size $size moves whole lines and rejects diagonal taps', () {
      final start = Board.createNormal(size);
      expect(game.tap(start, point: const Point(0, 0)), same(start));
      for (final point in [Point(0, size - 1), Point(size - 1, 0)]) {
        final next = game.tap(start, point: point);
        expect(next.blank, point);
        expect(
          next.chips.where((c) => c.currentPoint != c.targetPoint),
          hasLength(size - 1),
        );
        expect(game.tap(next, point: start.blank).isSolved(), isTrue);
        expect(start.isSolved(), isTrue);
      }
    });
  }
}
