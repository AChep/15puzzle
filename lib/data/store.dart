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
  static const darkKey = 'ui::dark_theme_enabled';
  static const speedKey = 'ui::speed_run_mode_enabled';

  @override
  Future<SavedState> load(int now) async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString('state');
    Snapshot? game;
    if (value != null) {
      try {
        game = readLegacy(value, now);
      } on FormatException {
        game = null;
      }
    }
    return (
      game: game ?? defaults().game,
      settings: (
        dark: prefs.getBool(darkKey),
        speedRun: prefs.getBool(speedKey) ?? false,
      ),
    );
  }

  @override
  Future<void> save(SavedState state, int now) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('state', writeLegacy(state.game, now));
    if (state.settings.dark case final dark?) {
      await prefs.setBool(darkKey, dark);
    } else {
      await prefs.remove(darkKey);
    }
    await prefs.setBool(speedKey, state.settings.speedRun);
  }
}
