import 'dart:math';

import 'package:fifteenpuzzle/data/board.dart';
import 'package:fifteenpuzzle/data/snapshot.dart';
import 'package:fifteenpuzzle/data/store.dart';
import 'package:fifteenpuzzle/main.dart';
import 'package:fifteenpuzzle/widgets/game/board.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Store implements GameStore {
  _Store(this.state);
  SavedState state;
  @override
  Future<SavedState> load(int now) async => state;
  @override
  Future<void> save(SavedState data, int now) async => state = data;
}

void main() {
  setUpAll(() async {
    await (FontLoader('ManRope')
          ..addFont(rootBundle.load('fonts/ManRope/manrope-regular.ttf'))
          ..addFont(rootBundle.load('fonts/ManRope/manrope-medium.ttf'))
          ..addFont(rootBundle.load('fonts/ManRope/manrope-bold.ttf')))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  testWidgets('tap, keyboard and modal focus preserve slide directions', (
    tester,
  ) async {
    final store = _Store(defaults());
    await tester.pumpWidget(FifteenApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('13'));
    await tester.pumpAndSettle();
    expect(store.state.game.board.blank, const Point(0, 3));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(store.state.game.board.blank, const Point(0, 2));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    expect(store.state.game.board.blank, const Point(0, 2));
    await tester.tap(find.bySemanticsLabel('5x5'));
    await tester.pumpAndSettle();
    expect(store.state.game.board.size, 5);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(store.state.game.board.blank, const Point(3, 4));
  });

  testWidgets('cancel restores a group, drag and fling commit once', (
    tester,
  ) async {
    final store = _Store(defaults());
    await tester.pumpWidget(FifteenApp(store: store));
    await tester.pumpAndSettle();
    final tile = find.text('13');
    final start = tester.getCenter(tile);
    final side = tester.getSize(find.byType(BoardWidget)).width / 4;
    final pan = await tester.startGesture(start);
    await pan.moveBy(Offset(side * .6, 0));
    await tester.pump();
    expect(tester.getCenter(tile).dx, greaterThan(start.dx));
    await pan.cancel();
    await tester.pumpAndSettle();
    expect(tester.getCenter(tile), start);
    expect(store.state.game.board.isSolved(), isTrue);
    await tester.drag(tile, Offset(side * .8, 0));
    await tester.pumpAndSettle();
    expect(store.state.game.board.blank, const Point(0, 3));
    await tester.fling(
      find.descendant(of: find.byType(BoardWidget), matching: find.text('15')),
      Offset(-side * .45, 0),
      1600,
    );
    await tester.pumpAndSettle();
    expect(store.state.game.board.isSolved(), isTrue);
  });

  testWidgets('speed run acts once on pointer down and shows offline victory', (
    tester,
  ) async {
    final board = Board.fromTiles(3, [1, 2, 3, 4, 5, 6, 0, 7, 8]);
    final store = _Store((
      game: Snapshot(board, startedAt: 1000, steps: 7),
      settings: (dark: true, speedRun: true),
    ));
    await tester.pumpWidget(FifteenApp(store: store, now: () => 2345));
    await tester.pumpAndSettle();
    final press = await tester.startGesture(tester.getCenter(find.text('8')));
    expect(store.state.game.playing, isFalse);
    await press.up();
    await tester.pumpAndSettle();
    expect(find.text('Congratulations!'), findsOneWidget);
    expect(find.text('0:01.3'), findsOneWidget);
    expect(find.text('Leaderboard'), findsNothing);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(store.state.game.board.isSolved(), isTrue);
  });

  testWidgets(
    'speed-run and normal boards expose labeled actions and a blank',
    (tester) async {
      for (final speed in [false, true]) {
        final store = _Store((
          game: Snapshot(Board.createNormal(5)),
          settings: (dark: speed, speedRun: speed),
        ));
        await tester.pumpWidget(FifteenApp(key: ValueKey(speed), store: store));
        await tester.pumpAndSettle();
        final tile = find.bySemanticsLabel(
          'Tile 24, row 5, column 4, in place',
        );
        expect(tile, findsOneWidget);
        expect(
          find.bySemanticsLabel('Blank space, row 5, column 5'),
          findsOneWidget,
        );
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        tester.semantics.tap(
          find.semantics.byLabel('Tile 24, row 5, column 4, in place'),
        );
        await tester.pumpAndSettle();
        expect(store.state.game.board.blank, const Point(3, 4));
      }
    },
  );

  testWidgets('reduced motion, interrupted moves, resize and teardown', (
    tester,
  ) async {
    Future<void> show(Board board, {bool reduced = false}) => tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Material(
            child: Center(child: BoardWidget(board: board, size: 400)),
          ),
        ),
      ),
    );
    final normal = Board.createNormal(5);
    final moved = Board.fromTiles(5, [
      ...normal.tiles.take(20),
      0,
      21,
      22,
      23,
      24,
    ]);
    await show(normal);
    final initial = tester.getCenter(find.text('21'));
    await show(moved, reduced: true);
    expect(tester.getCenter(find.text('21')), initial + const Offset(80, 0));
    for (var i = 0; i < 10; i++) {
      await show(normal);
      await tester.pump(const Duration(milliseconds: 30));
      await show(moved);
      await tester.pump(const Duration(milliseconds: 20));
      if (i.isEven) await show(Board.createNormal(3));
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('all board sizes in light and dark', (tester) async {
    const key = Key('boards');
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: key,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final brightness in Brightness.values)
                  Theme(
                    data: ThemeData(
                      brightness: brightness,
                      fontFamily: 'ManRope',
                      cardColor: brightness == Brightness.dark
                          ? const Color(0xff303030)
                          : Colors.white,
                    ),
                    child: Material(
                      color: brightness == Brightness.dark
                          ? Colors.black
                          : const Color(0xffdcdcdc),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final size in Board.sizes)
                            BoardWidget(
                              board: Board.createNormal(size),
                              size: 240,
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('goldens/boards.png'));
  });

  testWidgets('settings and victory stay readable with enlarged text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const key = Key('screen');
    final game = Snapshot(
      Board.fromTiles(3, [1, 2, 3, 4, 5, 6, 7, 0, 8]),
      startedAt: 1000,
      steps: 12,
    );
    final store = _Store((game: game, settings: (dark: true, speedRun: false)));
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: FifteenApp(store: store, now: () => 12345),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(key),
      matchesGoldenFile('goldens/settings.png'),
    );
    await tester.tap(find.text('Dark theme'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('8'));
    await tester.pumpAndSettle();
    expect(find.text('Congratulations!'), findsOneWidget);
    await expectLater(
      find.byKey(key),
      matchesGoldenFile('goldens/victory.png'),
    );
  });
}
