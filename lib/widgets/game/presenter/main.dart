import 'dart:math';

import 'package:fifteenpuzzle/data/legacy.dart';
import 'package:fifteenpuzzle/data/board.dart';
import 'package:fifteenpuzzle/data/result.dart';
import 'package:fifteenpuzzle/domain/game.dart';
import 'package:fifteenpuzzle/data/snapshot.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GamePresenterWidget extends StatefulWidget {
  static const supportedSizes = [3, 4, 5];

  final Widget child;

  final Function(Result)? onSolve;

  const GamePresenterWidget({super.key, required this.child, this.onSolve});

  static GamePresenterWidgetState of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_InheritedStateContainer>()!
        .data;
  }

  @override
  GamePresenterWidgetState createState() => GamePresenterWidgetState();
}

class GamePresenterWidgetState extends State<GamePresenterWidget>
    with WidgetsBindingObserver {
  static const timeStopped = 0;

  static const _keyState = 'state';

  final Game game = Game();

  Board? board;

  int? steps;

  int? time;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    board = null;
    steps = null;
    time = timeStopped;

    _loadState();
  }

  void _loadState() async {
    Snapshot? saved;
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getString(_keyState);
      if (value != null) {
        saved = readLegacy(value, DateTime.now().millisecondsSinceEpoch);
      }
    } on Exception {
      // Start a new board if the old snapshot is incomplete.
    }
    if (!mounted) return;
    setState(() {
      time = saved?.startedAt ?? 0;
      steps = saved?.steps ?? 0;
      board = saved?.board ?? _createBoard(4);
    });
  }

  Board _createBoard(int size) => Board.createNormal(size);

  void playStop() {
    if (isPlaying()) {
      stop();
    } else {
      play();
    }
  }

  void play() {
    assert(board != null);

    final now = DateTime.now().millisecondsSinceEpoch;
    setState(() {
      time = now;
      steps = 0;
      board = game.shuffle(
        game.hardest(board!),
        amount: board!.size * board!.size,
      );
    });
  }

  void stop() {
    setState(() {
      time = timeStopped;
      steps = 0;
    });
  }

  bool isPlaying() => time != timeStopped;

  void resize(int? size) {
    setState(() {
      time = timeStopped;
      steps = 0;
      board = _createBoard(size!);
    });
  }

  void tap({required Point<int> point}) {
    assert(board != null);

    setState(() {
      board = game.tap(board!, point: point);

      if (isPlaying()) {
        // Increment the amount of steps.
        steps = steps! + 1;

        // Stop if a user has solved the
        // board.
        if (board!.isSolved()) {
          final now = DateTime.now().millisecondsSinceEpoch;
          final result = Result(
            steps: steps,
            time: now - time!,
            size: board!.size,
          );

          widget.onSolve?.call(result);

          stop();
        }
      }
    });
  }

  /// Resets the board, keeping the `isPlaying` state
  /// the same.
  void reset() {
    setState(() {
      int timeFuture;
      if (isPlaying()) {
        final now = DateTime.now().millisecondsSinceEpoch;
        timeFuture = now;
      } else {
        timeFuture = timeStopped;
      }

      Board boardFuture;
      if (isPlaying()) {
        boardFuture = game.shuffle(
          game.hardest(board!),
          amount: board!.size * board!.size,
        );
      } else {
        boardFuture = _createBoard(board!.size);
      }

      time = timeFuture;
      steps = 0;
      board = boardFuture;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        try {
          _saveState();
        } on Exception {
          // Preferences can be unavailable on this device.
        }
        break;
      default:
        break;
    }
  }

  void _saveState() async {
    final prefs = await SharedPreferences.getInstance();
    if (board == null) return;
    final game = Snapshot(board!, startedAt: time!, steps: steps!);
    await prefs.setString(
      _keyState,
      writeLegacy(game, DateTime.now().millisecondsSinceEpoch),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (board == null) return const SizedBox.shrink();
    return _InheritedStateContainer(data: this, child: widget.child);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

class _InheritedStateContainer extends InheritedWidget {
  final GamePresenterWidgetState data;

  const _InheritedStateContainer({required this.data, required super.child});

  @override
  bool updateShouldNotify(_InheritedStateContainer old) => true;
}
