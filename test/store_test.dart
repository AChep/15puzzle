import 'dart:convert';
import 'dart:io';

import 'package:fifteenpuzzle/data/board.dart';
import 'package:fifteenpuzzle/data/snapshot.dart';
import 'package:fifteenpuzzle/data/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _Faults {
  var writes = 0;
  bool fail = true;
  bool skipWrite = false;
}

class _FlakyPreferences extends Fake implements SharedPreferencesAsync {
  final values = <String, Object>{};
  final faults = _Faults();

  @override
  Future<Map<String, Object>> getAll({Set<String>? allowList}) async => values;

  @override
  Future<String?> getString(String key) async => values[key] as String?;

  @override
  Future<void> setBool(String key, bool value) async => values[key] = value;

  @override
  Future<void> setString(String key, String value) async {
    faults.writes++;
    if (faults.fail) throw Exception('Write failed');
    if (!faults.skipWrite) values[key] = value;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const now = 1650000012345;
  final fixtures =
      jsonDecode(File('test/fixtures/v2.json').readAsStringSync()) as List;
  final legacy = Map<String, Object>.from(fixtures.last['preferences']);
  setUp(() {
    SharedPreferences.setMockInitialValues(legacy);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test(
    'upgrade preserves the legacy checkpoint and prefers subsequent moves',
    () async {
      final store = PreferencesStore();
      final original = await store.load(now);
      expect(original.game.steps, 7);
      final prefs = SharedPreferencesAsync();
      expect(await prefs.getBool(PreferencesStore.migrated), isTrue);
      await store.save((
        game: Snapshot(Board.createNormal(3)),
        settings: original.settings,
      ), now);
      await prefs.remove(PreferencesStore.migrated);
      final loaded = await PreferencesStore().load(now + 500);
      expect(loaded.game.board.size, 3);
      expect(loaded.settings, original.settings);
      expect(await prefs.getBool(PreferencesStore.migrated), isTrue);
      expect(
        (await SharedPreferences.getInstance()).get('state'),
        legacy['state'],
      );
    },
  );

  test('failed migration and read-back are safe to retry', () async {
    final prefs = _FlakyPreferences();
    final store = PreferencesStore(preferences: prefs);
    expect((await store.load(now)).game.steps, 7);
    expect(prefs.values, isEmpty);
    prefs.faults.fail = false;
    prefs.faults.skipWrite = true;
    await store.load(now);
    expect(prefs.values, isEmpty);
    prefs.faults.skipWrite = false;
    await store.load(now);
    expect(prefs.values[PreferencesStore.migrated], true);
  });

  test('invalid new saves fall back to the legacy layout', () async {
    final prefs = SharedPreferencesAsync();
    final store = PreferencesStore();
    await store.load(now);
    final valid =
        jsonDecode((await prefs.getString(PreferencesStore.key))!) as Map;
    for (final patch in [
      {'startedAt': now + 1},
      {'elapsed': -1},
      {'steps': -2},
      {'size': -1},
      {
        'tiles': [false],
      },
      {'tiles': List.filled(25, 0)},
    ]) {
      await prefs.setString(
        PreferencesStore.key,
        jsonEncode({...valid, ...patch}),
      );
      expect((await store.load(now)).game.steps, 7);
      expect(jsonDecode((await prefs.getString(PreferencesStore.key))!), valid);
    }
  });

  test(
    'bad legacy values keep valid preferences and allow a new game',
    () async {
      SharedPreferences.setMockInitialValues({
        'state': 'bad!',
        'ui::dark_theme_enabled': true,
      });
      final result = await PreferencesStore().load(now);
      expect(result.game.board.size, 4);
      expect(result.settings.dark, true);
    },
  );

  test(
    'rapid writes coalesce and a failure does not poison the queue',
    () async {
      final prefs = _FlakyPreferences();
      final store = PreferencesStore(preferences: prefs);
      await expectLater(store.save(defaults(), now), throwsException);
      prefs.faults.fail = false;
      await Future.wait([
        for (final size in Board.sizes)
          store.save((
            game: Snapshot(Board.createNormal(size)),
            settings: defaults().settings,
          ), now),
      ]);
      expect(prefs.faults.writes, 2);
      expect((await store.load(now)).game.board.size, 5);
    },
  );
}
