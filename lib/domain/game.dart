import 'dart:math';

import 'package:fifteenpuzzle/data/board.dart';
import 'package:fifteenpuzzle/domain/starting_positions.dart';

class Game {
  Game({Random? random}) : _random = random ?? Random();
  final Random _random;

  Board hardest(Board board) {
    final choices = switch (board.size) {
      3 => startingPositions3X3,
      4 => startingPositions4X4,
      5 => startingPositions5X5,
      _ => throw ArgumentError.value(board.size),
    };
    return Board.fromTiles(
      board.size,
      choices[_random.nextInt(choices.length)],
    );
  }

  Board start(Board board) =>
      shuffle(hardest(board), amount: board.size * board.size);

  /// Walk from a solvable board. As in v2, off-board attempts are skipped.
  Board shuffle(Board board, {int amount = 300}) {
    final tiles = board.tiles.toList();
    final size = board.size;
    var blank = board.blank;
    const directions = [Point(0, -1), Point(1, 0), Point(0, 1), Point(-1, 0)];
    for (var i = 0; i < amount; i++) {
      final next = blank + directions[_random.nextInt(directions.length)];
      if (!board.contains(next)) continue;
      tiles[blank.y * size + blank.x] = tiles[next.y * size + next.x];
      blank = next;
    }
    tiles[blank.y * size + blank.x] = 0;
    return Board.fromTiles(size, tiles);
  }

  Board tap(Board board, {required Point<int> point}) {
    final delta = board.destination(point) - point;
    if (delta == const Point<int>(0, 0)) return board;
    final tiles = board.tiles.toList();
    tiles[point.y * board.size + point.x] = 0;
    for (final chip in board.slidingChips(point)) {
      final target = chip.currentPoint + delta;
      tiles[target.y * board.size + target.x] = chip.number + 1;
    }
    return Board.fromTiles(board.size, tiles);
  }
}
