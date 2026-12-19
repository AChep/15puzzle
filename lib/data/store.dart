import 'dart:convert';

import 'package:fifteenpuzzle/config/ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'board.dart';
import 'legacy.dart';
import 'snapshot.dart';

typedef SavedState = ({Snapshot game, Settings settings});

SavedState defaults() => (
  game: Snapshot(Board.createNormal(4)),
  settings: (dark: null, speedRun: false),
);

abstract interface class GameStore {
  Future<SavedState> load(int now);
  Future<void> save(SavedState state, int now);
}

class PreferencesStore implements GameStore {
  PreferencesStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const key = 'fifteen.save.v1';
  static const migrated = 'fifteen.migrated.v1';
  final SharedPreferencesAsync _preferences;
  Future<void> _writes = Future.value();
  int _revision = 0;

  @override
  Future<SavedState> load(int now) async {
    final data = await _preferences.getAll(allowList: {key, migrated});
    final raw = data[key];
    if (raw is String) {
      try {
        final state = _decode(raw, now);
        // A previous run may have stopped after writing but before marking.
        if (data[migrated] != true) await _markMigrated();
        return state;
      } on FormatException {
        // Recover from the untouched v2 checkpoint if possible.
      }
    }

    // The async API uses a different Android backend and key prefix. Explicitly
    // read just the three legacy keys, without clearing the original store.
    final legacy = await SharedPreferences.getInstance();
    Snapshot? game;
    if (legacy.get('state') case final String value) {
      try {
        game = readLegacy(value, now);
      } on FormatException {
        // Invalid game data must not discard usable theme or input settings.
      }
    }
    final dark = legacy.get('ui::dark_theme_enabled');
    final fallback = (
      game: game ?? defaults().game,
      settings: (
        dark: dark is bool ? dark : null,
        speedRun: legacy.get('ui::speed_run_mode_enabled') == true,
      ),
    );
    // Don't replace an unreadable record with a blank game during startup.
    if (raw == null || game != null) {
      try {
        final encoded = _encode(fallback, now);
        await _preferences.setString(key, encoded);
        if (await _preferences.getString(key) == encoded) await _markMigrated();
      } on Exception {
        // Keep the restored session playable. Future saves can retry.
      }
    }
    return fallback;
  }

  Future<void> _markMigrated() async {
    try {
      await _preferences.setBool(migrated, true);
    } on Exception {
      // The read-back already succeeded. Retry this marker next launch.
    }
  }

  @override
  Future<void> save(SavedState state, int now) {
    // Serialize backend writes, skipping queued states superseded by faster taps.
    final revision = ++_revision;
    final operation = _writes.then((_) async {
      if (revision == _revision) {
        await _preferences.setString(key, _encode(state, now));
      }
    });
    // The caller sees errors, but a failed operation cannot block future writes.
    _writes = operation.catchError((Object _) {});
    return operation;
  }

  String _encode(SavedState state, int now) => jsonEncode({
    'version': 1,
    'size': state.game.board.size,
    'tiles': state.game.board.tiles,
    'startedAt': state.game.startedAt,
    'elapsed': state.game.playing ? now - state.game.startedAt : 0,
    'steps': state.game.steps,
    'dark': state.settings.dark,
    'speedRun': state.settings.speedRun,
  });

  SavedState _decode(String raw, int now) {
    if (raw.length > 4096) throw const FormatException('Oversize save');
    if (jsonDecode(raw)
        case {
          'version': 1,
          'size': final int size,
          'tiles': final List tiles,
          'startedAt': final int startedAt,
          'elapsed': final int elapsed,
          'steps': final int steps,
          'dark': final bool? dark,
          'speedRun': final bool speedRun,
        }
        when tiles.every((t) => t is int)) {
      final game = Snapshot(
        Board.fromTiles(size, tiles.cast<int>()),
        startedAt: startedAt,
        steps: steps,
      );
      game.validate(elapsed: elapsed, now: now);
      return (game: game, settings: (dark: dark, speedRun: speedRun));
    }
    throw const FormatException('Invalid saved game');
  }
}
