import 'package:fifteenpuzzle/data/result.dart';
import 'package:fifteenpuzzle/links.dart';
import 'package:fifteenpuzzle/play_games.dart';
import 'package:fifteenpuzzle/widgets/game/format.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

class GameVictoryDialog extends StatelessWidget {
  final Result result;

  final String Function(int) timeFormatter;

  GameVictoryDialog({
    required this.result,
    this.timeFormatter = formatElapsedTime,
  });

  @override
  Widget build(BuildContext context) {
    final timeFormatted = timeFormatter(result.time);
    final actions = <Widget>[
      new TextButton(
        child: new Text("Share"),
        onPressed: () {
          final box = context.findRenderObject() as RenderBox;
          SharePlus.instance.share(
            ShareParams(
              sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
              text:
                  "I have solved the Game of Fifteen's "
                  "${result.size}x${result.size} puzzle in $timeFormatted "
                  "with just ${result.steps} steps! Check it out: $URL_REPOSITORY",
            ),
          );
        },
      ),
      new TextButton(
        child: new Text("Close"),
        onPressed: () {
          Navigator.of(context).pop();
        },
      ),
    ];

    if (PlayGamesContainer.of(context).isSupported!) {
      actions.insert(
        0,
        new TextButton(
          child: new Text("Leaderboard"),
          onPressed: () {
            final playGames = PlayGamesContainer.of(context);
            playGames.showLeaderboard(
              key: PlayGames.getLeaderboardOfSize(result.size),
            );
          },
        ),
      );
    }

    return AlertDialog(
      title: Center(
        child: Text(
          "Congratulations!",
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            "You've successfuly completed the ${result.size}x${result.size} puzzle",
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text('Time:', style: Theme.of(context).textTheme.bodySmall),
                  Text(
                    timeFormatted,
                    style: Theme.of(context).textTheme.displaySmall!.copyWith(
                      color: Theme.of(context).textTheme.bodyLarge!.color,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text('Steps:', style: Theme.of(context).textTheme.bodySmall),
                  Text(
                    '${result.steps}',
                    style: Theme.of(context).textTheme.displaySmall!.copyWith(
                      color: Theme.of(context).textTheme.bodyLarge!.color,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      actions: actions,
    );
  }
}
