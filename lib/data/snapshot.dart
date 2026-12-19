import 'board.dart';

class Snapshot {
  const Snapshot(this.board, {this.startedAt = 0, this.steps = 0});

  final Board board;
  final int startedAt;
  final int steps;

  bool get playing => startedAt != 0;

  void validate({required int elapsed, required int now}) {
    if (startedAt < 0 ||
        startedAt > now ||
        steps < 0 ||
        elapsed < 0 ||
        (playing && (elapsed > now - startedAt || board.isSolved())) ||
        (!playing && steps != 0)) {
      throw const FormatException('Invalid saved game');
    }
  }
}
