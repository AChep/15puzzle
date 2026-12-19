import 'dart:convert';
import 'dart:math';

import 'package:fifteenpuzzle/data/legacy.dart';
import 'package:fifteenpuzzle/data/board.dart';
import 'package:fifteenpuzzle/data/result.dart';
import 'package:fifteenpuzzle/domain/game.dart';
import 'package:fifteenpuzzle/utils/serializable.dart';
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

  final Game game = Game.instance;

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
    dynamic jsonMap;
    try {
      final prefs = await SharedPreferences.getInstance();

      final plainText = decodeLegacyState(prefs.getString(_keyState) ?? '');
      jsonMap = json.decode(plainText);
    } on Exception {
      jsonMap = <String, dynamic>{};
    }

    int? elapsedTime;
    int? time;
    int? steps;
    Board? board;

    try {
      final deserializer = MapSerializeInput(map: jsonMap);
      const boardFactory = BoardDeserializableFactory();
      elapsedTime = deserializer.readInt();
      time = deserializer.readInt();
      steps = deserializer.readInt();
      board = deserializer.readDeserializable(boardFactory);
    } catch (_) {
      board = null;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    if ( // validate time
    time == null ||
        time < 0 ||
        time > now ||
        elapsedTime == null ||
        elapsedTime < 0 ||
        time > 0 && elapsedTime > now - time ||
        // validate steps
        steps == null ||
        steps < 0 ||
        // validate board
        board == null) {
      time = timeStopped;
      steps = 0;
      // Initialize empty board with a classic
      // pattern.
      const size = 4;
      board = _createBoard(size);
    }

    if (!mounted) return;
    setState(() {
      this.time = time;
      this.steps = steps;
      this.board = board;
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
    final serializer = MapSerializeOutput();

    if (board == null) {
      // A background event may arrive while the game is loading.
      return;
    }

    // Write the delta of time, so user can not close the app, change
    // time and go back so easily.
    final now = DateTime.now().millisecondsSinceEpoch;
    final elapsedTime = now - time!;

    serializer.writeInt(elapsedTime);
    serializer.writeInt(time);
    serializer.writeInt(steps);
    serializer.writeSerializable(board);

    final plainText = serializer.toJsonString();
    final encryptedText = encodeLegacyState(plainText);
    prefs.setString(_keyState, encryptedText);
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
