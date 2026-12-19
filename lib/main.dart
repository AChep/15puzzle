import 'dart:async';

import 'package:fifteenpuzzle/config/ui.dart';
import 'package:fifteenpuzzle/billing/scope.dart';
import 'package:fifteenpuzzle/data/store.dart';
import 'package:fifteenpuzzle/domain/session.dart';
import 'package:fifteenpuzzle/play_games.dart';
import 'package:fifteenpuzzle/widgets/game/page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    BillingScope(
      child: FifteenApp(store: PreferencesStore(), games: PlayGames.connect()),
    ),
  );
}

class FifteenApp extends StatefulWidget {
  const FifteenApp({
    super.key,
    required this.store,
    this.games,
    this.now = wallTime,
  });

  final GameStore store;
  final Future<PlayGames?>? games;
  final int Function() now;

  @override
  State<FifteenApp> createState() => _FifteenAppState();
}

class _FifteenAppState extends State<FifteenApp> with WidgetsBindingObserver {
  GameSession? _session;
  SettingsController? _settings;
  bool _canSave = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_restore());
  }

  Future<void> _restore() async {
    SavedState data;
    try {
      data = await widget.store.load(widget.now());
      _canSave = true;
    } catch (error) {
      debugPrint('Could not load game: ${error.runtimeType}');
      // Avoid overwriting inaccessible data with defaults.
      data = defaults();
    }
    if (!mounted) return;
    setState(() {
      _session = GameSession(data.game, now: widget.now)..addListener(_save);
      _settings = SettingsController(data.settings)..addListener(_save);
    });
  }

  void _save() {
    final session = _session;
    if (session == null || !_canSave) return;
    final state = (game: session.value, settings: _settings!.value);
    unawaited(
      widget.store.save(state, widget.now()).catchError((Object error) {
        debugPrint('Could not save game: ${error.runtimeType}');
      }),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _save();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _save();
    _session?.dispose();
    _settings?.dispose();
    super.dispose();
  }

  ThemeData _theme(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: Colors.blue,
      brightness: brightness,
    ).copyWith(secondary: Colors.amberAccent, onSecondary: Colors.black);
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: brightness == Brightness.dark
          ? const Color(0xff121212)
          : const Color(0xfffafafa),
      cardColor: brightness == Brightness.dark
          ? const Color(0xff303030)
          : Colors.white,
      fontFamily: 'ManRope',
      dialogTheme: const DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = _settings;
    if (settings == null) return const SizedBox.shrink();
    return ValueListenableBuilder(
      valueListenable: settings,
      builder: (context, config, _) => MaterialApp(
        title: 'Game of Fifteen',
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        themeMode: switch (config.dark) {
          true => ThemeMode.dark,
          false => ThemeMode.light,
          null => ThemeMode.system,
        },
        home: FutureBuilder<PlayGames?>(
          future: widget.games,
          builder: (_, snapshot) => GamePage(
            games: snapshot.data,
            session: _session!,
            settings: settings,
          ),
        ),
      ),
    );
  }
}
