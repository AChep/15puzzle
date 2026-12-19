import 'dart:async';

import 'package:fifteenpuzzle/play_games.dart';
import 'package:fifteenpuzzle/widgets/game/material/page.dart';
import 'package:fifteenpuzzle/widgets/game/material/victory.dart';
import 'package:fifteenpuzzle/widgets/game/presenter/main.dart';
import 'package:material_ui/material_ui.dart';

class GamePage extends StatelessWidget {
  const GamePage({super.key, this.games});

  final PlayGames? games;

  @override
  Widget build(BuildContext context) => GamePresenterWidget(
    onSolve: (result) {
      unawaited(games?.submit(result));
      showDialog<void>(
        context: context,
        builder: (context) => GameVictoryDialog(result: result, games: games),
      );
    },
    child: GameMaterialPage(),
  );
}
