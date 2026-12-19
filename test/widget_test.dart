import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:fifteenpuzzle/data/result.dart';
import 'package:fifteenpuzzle/widgets/game/presenter/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final fixtures =
      jsonDecode(File('test/fixtures/v2.json').readAsStringSync()) as List;
  for (final fixture in fixtures) {
    final size = fixture['size'] as int;
    final timed = fixture['timed'] as bool;
    testWidgets('restore v2 size $size timed=$timed and solve once', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues(
        Map<String, Object>.from(fixture['preferences']),
      );
      final results = <Result>[];
      await tester.pumpWidget(
        GamePresenterWidget(onSolve: results.add, child: const SizedBox()),
      );
      await tester.pumpAndSettle();
      final state = tester.state<GamePresenterWidgetState>(
        find.byType(GamePresenterWidget),
      );
      expect(state.board!.blank, Point(0, size - 1));
      expect(state.steps, timed ? 7 : 0);
      expect(state.time, timed ? 1650000000000 : 0);
      state.tap(point: const Point(1, 0));
      expect(state.steps, timed ? 8 : 0);
      state.tap(point: Point(size - 1, size - 1));
      expect(state.board!.isSolved(), isTrue);
      expect(state.isPlaying(), isFalse);
      expect(results, hasLength(timed ? 1 : 0));
      if (timed) {
        expect(results.single.steps, 9);
        expect(results.single.time, greaterThanOrEqualTo(12345));
      }
      state.tap(point: Point(0, size - 1));
      state.reset();
      expect(state.board!.isSolved(), isTrue);
      expect(state.isPlaying(), isFalse);
      state.play();
      state.reset();
      expect(state.isPlaying(), isTrue);
      expect(state.steps, 0);
      state.stop();
      expect(state.isPlaying(), isFalse);
      state.play();
      state.resize(3);
      expect(state.isPlaying(), isFalse);
      expect(state.board!.size, 3);
      expect(results, hasLength(timed ? 1 : 0));
    });
  }
}
