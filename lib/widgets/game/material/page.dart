import 'dart:math';

import 'package:fifteenpuzzle/config/ui.dart';
import 'package:fifteenpuzzle/widgets/game/board.dart';
import 'package:fifteenpuzzle/widgets/game/material/control.dart';
import 'package:fifteenpuzzle/widgets/game/material/sheets.dart';
import 'package:fifteenpuzzle/widgets/game/material/steps.dart';
import 'package:fifteenpuzzle/widgets/game/material/stopwatch.dart';
import 'package:fifteenpuzzle/domain/session.dart';
import 'package:fifteenpuzzle/widgets/icons/app.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class GameMaterialPage extends StatelessWidget {
  /// Maximum size of the board,
  /// in pixels.
  static const kMaxBoardSize = 400.0;

  static const kBoardMargin = 16.0;

  static const kBoardPadding = 4.0;

  final FocusNode _boardFocus = FocusNode();

  GameMaterialPage({
    super.key,
    required this.session,
    required this.settings,
    required this.onTap,
  });
  final GameSession session;
  final SettingsController settings;
  final ValueChanged<Point<int>> onTap;

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenWidth =
        MediaQuery.of(context).orientation == Orientation.portrait
        ? screenSize.width
        : screenSize.height;
    final screenHeight =
        MediaQuery.of(context).orientation == Orientation.portrait
        ? screenSize.height
        : screenSize.width;

    final isTallScreen = screenHeight > 800 || screenHeight / screenWidth > 1.9;
    final isLargeScreen = screenWidth > 400;

    final fabWidget = _buildFab(context);
    final boardWidget = _buildBoard(context);
    return OrientationBuilder(
      builder: (context, orientation) {
        final statusWidget = Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            GameStopwatchWidget(
              time: session.value.startedAt,
              fontSize: orientation == Orientation.landscape && !isLargeScreen
                  ? 56.0
                  : 72.0,
            ),
            GameStepsWidget(steps: session.value.steps),
          ],
        );

        if (orientation == Orientation.portrait) {
          //
          // Portrait layout
          //
          return Scaffold(
            body: SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  isTallScreen
                      ? SizedBox(
                          height: 56,
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                const AppIcon(size: 24.0),
                                const SizedBox(width: 16.0),
                                Text(
                                  'Game of Fifteen',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ],
                            ),
                          ),
                        )
                      : const SizedBox(height: 0),
                  const SizedBox(height: 32.0),
                  Center(child: statusWidget),
                  const SizedBox(height: 16.0),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: boardWidget,
                    ),
                  ),
                  isLargeScreen && isTallScreen
                      ? const SizedBox(height: 116.0)
                      : const SizedBox(height: 72.0),
                ],
              ),
            ),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerFloat,
            floatingActionButton: fabWidget,
          );
        } else {
          //
          // Landscape layout
          //
          return Scaffold(
            body: SafeArea(
              child: Row(
                children: <Widget>[
                  Expanded(flex: 3, child: boardWidget),
                  Expanded(
                    flex: 2,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        statusWidget,
                        SizedBox(height: 48.0),
                        fabWidget,
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }
      },
    );
  }

  Widget _buildBoard(BuildContext context) {
    final background = Theme.of(context).brightness == Brightness.dark
        ? Colors.black54
        : Colors.black12;
    return Center(
      child: Container(
        margin: EdgeInsets.all(kBoardMargin),
        padding: EdgeInsets.all(kBoardPadding),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16.0),
        ),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final puzzleSize = min(
              min(constraints.maxWidth, constraints.maxHeight),
              kMaxBoardSize - (kBoardMargin + kBoardPadding) * 2,
            );

            return KeyboardListener(
              autofocus: true,
              focusNode: _boardFocus,
              onKeyEvent: (event) {
                if (event is! KeyDownEvent) {
                  return;
                }

                int offsetY = 0;
                int offsetX = 0;
                switch (event.logicalKey.keyId) {
                  case 0x100070052: // arrow up
                    offsetY = 1;
                    break;
                  case 0x100070050: // arrow left
                    offsetX = 1;
                    break;
                  case 0x10007004f: // arrow right
                    offsetX = -1;
                    break;
                  case 0x100070051: // arrow down
                    offsetY = -1;
                    break;
                  default:
                    return;
                }
                final tapPoint =
                    session.value.board.blank + Point(offsetX, offsetY);
                if (tapPoint.x < 0 ||
                    tapPoint.x >= session.value.board.size ||
                    tapPoint.y < 0 ||
                    tapPoint.y >= session.value.board.size) {
                  return;
                }

                onTap(tapPoint);
              },
              child: BoardWidget(
                isSpeedRunModeEnabled: settings.value.speedRun,
                board: session.value.board,
                size: puzzleSize,
                onTap: (point) {
                  onTap(point);
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFab(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: 48,
          height: 48,
          child: Material(
            elevation: 0.0,
            color: Colors.transparent,
            shape: CircleBorder(),
            child: InkWell(
              onTap: () {
                session.reset();
              },
              customBorder: CircleBorder(),
              child: Icon(Icons.refresh, semanticLabel: "Reset"),
            ),
          ),
        ),
        const SizedBox(width: 16.0),
        GamePlayStopButton(
          isPlaying: session.value.playing,
          onTap: () {
            session.toggle();
          },
        ),
        const SizedBox(width: 16.0),
        SizedBox(
          width: 48,
          height: 48,
          child: Material(
            elevation: 0.0,
            color: Colors.transparent,
            shape: CircleBorder(),
            child: InkWell(
              onTap: () {
                // Show the modal bottom sheet on
                // tap on "More" icon.
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (BuildContext context) {
                    return ListenableBuilder(
                      listenable: settings,
                      builder: (context, _) => createMoreBottomSheet(
                        context,
                        settings: settings,
                        call: session.resize,
                      ),
                    );
                  },
                );
              },
              customBorder: CircleBorder(),
              child: Icon(Icons.more_vert, semanticLabel: "Settings"),
            ),
          ),
        ),
      ],
    );
  }
}
