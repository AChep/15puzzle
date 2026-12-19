import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:fifteenpuzzle/data/store.dart';
import 'package:fifteenpuzzle/domain/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fixtures =
      jsonDecode(File('test/fixtures/v2.json').readAsStringSync()) as List;
  for (final fixture in fixtures) {
    final size = fixture['size'] as int;
    final timed = fixture['timed'] as bool;
    test('restore v2 size $size timed=$timed and solve once', () async {
      var now = 1650000012345;
      SharedPreferences.setMockInitialValues(
        Map<String, Object>.from(fixture['preferences']),
      );
      final state = await PreferencesStore().load(now);
      expect(state.settings.dark, size == 3 ? null : size == 4);
      expect(state.settings.speedRun, timed);
      final session = GameSession(state.game, now: () => now);
      addTearDown(session.dispose);
      expect(session.value.board.blank, Point(0, size - 1));
      expect(session.value.steps, timed ? 7 : 0);
      expect(session.value.startedAt, timed ? 1650000000000 : 0);
      expect(session.tap(const Point(1, 0)), isNull);
      expect(session.value.steps, timed ? 8 : 0);
      now += 1000;
      final result = session.tap(Point(size - 1, size - 1));
      expect(session.value.board.isSolved(), isTrue);
      expect(session.value.playing, isFalse);
      expect(result?.steps, timed ? 9 : null);
      expect(result?.time, timed ? 13345 : null);
      expect(session.tap(Point(0, size - 1)), isNull);
      session.reset();
      expect(session.value.board.isSolved(), isTrue);
      expect(session.value.playing, isFalse);
      session.toggle();
      now += 1000;
      expect(session.elapsed, 1000);
      session.reset();
      expect(session.elapsed, 0);
      expect(session.value.playing, isTrue);
      expect(session.value.steps, 0);
      session.stop();
      expect(session.value.playing, isFalse);
      session.play();
      session.resize(3);
      expect(session.value.playing, isFalse);
      expect(session.value.board.size, 3);
    });
  }
}
