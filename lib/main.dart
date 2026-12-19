import 'package:fifteenpuzzle/config/ui.dart';
import 'package:fifteenpuzzle/play_games.dart';
import 'package:fifteenpuzzle/widgets/game/page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ConfigUiContainer(child: FifteenApp(games: PlayGames.connect())));
}

class FifteenApp extends StatelessWidget {
  const FifteenApp({super.key, this.games});

  final Future<PlayGames?>? games;

  ThemeData _theme(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: Colors.blue,
      brightness: brightness,
    ).copyWith(secondary: Colors.amberAccent, onSecondary: Colors.black);
    return ThemeData(
      colorScheme: scheme,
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
    final dark = ConfigUiContainer.of(context).useDarkTheme;
    return MaterialApp(
      title: 'Game of Fifteen',
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: switch (dark) {
        true => ThemeMode.dark,
        false => ThemeMode.light,
        null => ThemeMode.system,
      },
      home: FutureBuilder<PlayGames?>(
        future: games,
        builder: (_, snapshot) => GamePage(games: snapshot.data),
      ),
    );
  }
}
