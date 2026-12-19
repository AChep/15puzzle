import 'dart:async';

import 'package:fifteenpuzzle/config/ui.dart';
import 'package:fifteenpuzzle/domain/session.dart';
import 'package:fifteenpuzzle/play_games.dart';
import 'package:fifteenpuzzle/widgets/game/material/page.dart';
import 'package:fifteenpuzzle/widgets/game/material/victory.dart';
import 'package:material_ui/material_ui.dart';

class GamePage extends StatelessWidget {
  const GamePage({
    super.key,
    required this.session,
    required this.settings,
    this.games,
  });

  final GameSession session;
  final SettingsController settings;
  final PlayGames? games;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) => GameMaterialPage(
      session: session,
      settings: settings,
      onTap: (point) {
        final result = session.tap(point);
        if (result == null) return;
        unawaited(games?.submit(result));
        showDialog<void>(
          context: context,
          builder: (context) => GameVictoryDialog(result: result, games: games),
        );
      },
    ),
  );
}
