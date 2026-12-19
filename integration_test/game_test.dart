import 'package:fifteenpuzzle/main.dart' as app;
import 'package:fifteenpuzzle/widgets/game/board.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('resize, move, reset and restore through the platform store', (
    tester,
  ) async {
    Future<void> launch() async {
      app.main();
      // Real platform I/O can complete after the first idle frame.
      for (
        var i = 0;
        i < 100 && find.byType(BoardWidget).evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(BoardWidget), findsOneWidget);
      await tester.pumpAndSettle();
    }

    await launch();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('5x5'));
    await tester.pumpAndSettle();
    BoardWidget board() => tester.widget(find.byType(BoardWidget));
    expect(board().board.size, 5);
    await tester.tap(find.text('21'));
    await tester.pumpAndSettle();
    expect(board().board.blank.x, 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(board().board.blank.x, 1);
    await tester.tap(find.byTooltip('Reset'));
    await tester.pumpAndSettle();
    expect(board().board.isSolved(), isTrue);
    await tester.tap(find.byTooltip('Play'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byTooltip('Stop'));
    await tester.pumpAndSettle();
    final tiles = board().board.tiles;
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await launch();
    expect(board().board.tiles, tiles);
  });
}
