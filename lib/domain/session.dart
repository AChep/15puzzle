import 'dart:math';

import 'package:fifteenpuzzle/data/board.dart';
import 'package:fifteenpuzzle/data/result.dart';
import 'package:fifteenpuzzle/data/snapshot.dart';
import 'package:flutter/foundation.dart';

import 'game.dart';

int wallTime() => DateTime.now().millisecondsSinceEpoch;

/// The timer runs across app suspension. Only moves and controls notify the UI.
class GameSession extends ValueNotifier<Snapshot> {
  GameSession(super.value, {Game? game, this.now = wallTime})
    : _game = game ?? Game();

  final Game _game;
  // Restored boards and timestamps come from editable local preferences.
  // Only a new shuffle in this process starts a ranked run.
  bool _startedHere = false;
  final int Function() now;

  int get elapsed => value.playing ? max(0, now() - value.startedAt) : 0;

  void play() {
    _startedHere = true;
    value = Snapshot(_game.start(value.board), startedAt: now());
  }

  void stop() => value = Snapshot(value.board);
  void toggle() => value.playing ? stop() : play();
  void resize(int size) => value = Snapshot(Board.createNormal(size));
  void reset() => value.playing ? play() : resize(value.board.size);

  Result? tap(Point<int> point) {
    final current = value;
    if (!current.board.contains(point) || current.board.blank == point) {
      return null;
    }
    final board = _game.tap(current.board, point: point);
    if (!current.playing) {
      if (board != current.board) value = Snapshot(board);
      return null;
    }
    // v2 counts every tile tap, including a tile outside the blank's row/column.
    final steps = current.steps + 1;
    if (board.isSolved()) {
      final time = elapsed;
      final result = Result(
        size: board.size,
        steps: steps,
        time: time,
        eligibleForRanking: _startedHere && time > 0,
      );
      value = Snapshot(board);
      return result;
    }
    value = Snapshot(board, startedAt: current.startedAt, steps: steps);
    return null;
  }
}
