import 'dart:math';

import 'package:fifteenpuzzle/config/ui.dart';
import 'package:fifteenpuzzle/domain/session.dart';
import 'package:fifteenpuzzle/widgets/game/board.dart';
import 'package:fifteenpuzzle/widgets/game/material/control.dart';
import 'package:fifteenpuzzle/widgets/game/material/sheets.dart';
import 'package:fifteenpuzzle/widgets/game/material/stopwatch.dart';
import 'package:fifteenpuzzle/widgets/icons/app.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class GameMaterialPage extends StatelessWidget {
  const GameMaterialPage({
    super.key,
    required this.session,
    required this.settings,
    required this.onTap,
  });

  final GameSession session;
  final SettingsController settings;
  final ValueChanged<Point<int>> onTap;

  static const kMaxBoardSize = 480.0;

  @override
  Widget build(BuildContext context) {
    final current = session.value;
    final status = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GameStopwatchWidget(
          playing: current.playing,
          elapsed: () => session.elapsed,
        ),
        const SizedBox(height: 4),
        Text(
          current.steps == 1 ? '1 step' : '${current.steps} steps',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ],
    );
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Reset',
          onPressed: session.reset,
          icon: const Icon(Icons.refresh),
        ),
        const SizedBox(width: 16),
        GamePlayStopButton(isPlaying: current.playing, onTap: session.toggle),
        const SizedBox(width: 16),
        IconButton(
          tooltip: 'Settings',
          icon: const Icon(Icons.more_vert),
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            useSafeArea: true,
            builder: (context) => ListenableBuilder(
              listenable: settings,
              builder: (context, _) => createMoreBottomSheet(
                context,
                settings: settings,
                call: session.resize,
                currentSize: current.board.size,
              ),
            ),
          ),
        ),
      ],
    );

    final board = current.board;
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyUpEvent) return KeyEventResult.ignored;
        final offset = switch (event.logicalKey) {
          LogicalKeyboardKey.arrowUp => const Point(0, 1),
          LogicalKeyboardKey.arrowLeft => const Point(1, 0),
          LogicalKeyboardKey.arrowRight => const Point(-1, 0),
          LogicalKeyboardKey.arrowDown => const Point(0, -1),
          _ => null,
        };
        if (offset == null) return KeyEventResult.ignored;
        final point = board.blank + offset;
        if (board.contains(point)) onTap(point);
        return KeyEventResult.handled;
      },
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final height = constraints.maxHeight;
              final wide = width >= 500 && width > height;
              final title = FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppIcon(size: 26),
                    const SizedBox(width: 12),
                    Text(
                      'Game of Fifteen',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              );
              final panel = FittedBox(fit: BoxFit.scaleDown, child: status);
              final buttons = FittedBox(fit: BoxFit.scaleDown, child: controls);

              if (wide) {
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 920),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(flex: 3, child: _board(context)),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 2,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (height >= 440) ...[
                                  title,
                                  const SizedBox(height: 36),
                                ],
                                Flexible(child: panel),
                                SizedBox(height: min(40, height * .08)),
                                buttons,
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              final showTitle = height >= 700;
              final side = min(
                kMaxBoardSize,
                min(width - 32, height * (showTitle ? .56 : .59)),
              );
              return Center(
                child: SizedBox(
                  width: max(0, side),
                  height: min(height, 890),
                  child: Column(
                    children: [
                      if (showTitle) ...[const SizedBox(height: 20), title],
                      Expanded(flex: 3, child: Center(child: panel)),
                      SizedBox.square(
                        dimension: max(0, side),
                        child: _board(context),
                      ),
                      Expanded(flex: 2, child: Center(child: buttons)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _board(BuildContext context) {
    final board = session.value.board;
    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.black54
                : Colors.black12,
            borderRadius: BorderRadius.circular(16),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return BoardWidget(
                isSpeedRunModeEnabled: settings.value.speedRun,
                board: board,
                size: constraints.maxWidth,
                onTap: onTap,
              );
            },
          ),
        ),
      ),
    );
  }
}
