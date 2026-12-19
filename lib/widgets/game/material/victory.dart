import 'package:fifteenpuzzle/data/result.dart';
import 'package:fifteenpuzzle/links.dart';
import 'package:fifteenpuzzle/play_games.dart';
import 'package:fifteenpuzzle/widgets/game/format.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

class GameVictoryDialog extends StatelessWidget {
  final Result result;
  final PlayGames? games;

  final String Function(int) timeFormatter;

  const GameVictoryDialog({
    super.key,
    required this.result,
    this.games,
    this.timeFormatter = formatElapsedTime,
  });

  @override
  Widget build(BuildContext context) {
    final timeFormatted = timeFormatter(result.time);
    final actions = <Widget>[
      TextButton(
        child: Text("Share"),
        onPressed: () async {
          final box = context.findRenderObject() as RenderBox;
          final text =
              "I solved the ${result.size}×${result.size} puzzle in $timeFormatted "
              "with ${result.steps} steps! $urlRepository";
          try {
            final shared = await SharePlus.instance.share(
              ShareParams(
                mailToFallbackEnabled: false,
                sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
                text: text,
              ),
            );
            if (shared.status != ShareResultStatus.unavailable) return;
          } on UnsupportedError {
            // Sharing is optional on this platform.
          } on Exception {
            // Some browsers and desktop environments lack a share target.
          }
          if (!context.mounted) return;
          await showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Share result'),
              content: SelectableText(text),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
                TextButton(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: text));
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Copy'),
                ),
              ],
            ),
          );
        },
      ),
      TextButton(
        child: Text("Close"),
        onPressed: () {
          Navigator.of(context).pop();
        },
      ),
    ];

    if (games case final service?) {
      actions.insert(
        0,
        TextButton(
          child: Text("Leaderboard"),
          onPressed: () async {
            if (!await service.show(result.size) && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Leaderboard unavailable')),
              );
            }
          },
        ),
      );
    }

    return AlertDialog(
      scrollable: true,
      title: const FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text('Congratulations!'),
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('You solved the ${result.size}×${result.size} puzzle.'),
          const SizedBox(height: 16),
          Wrap(
            spacing: 32,
            runSpacing: 12,
            children: [
              _stat(context, 'Time', timeFormatted),
              _stat(context, 'Steps', '${result.steps}'),
            ],
          ),
        ],
      ),
      actions: actions,
    );
  }

  Widget _stat(BuildContext context, String name, String value) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(name, style: Theme.of(context).textTheme.bodySmall),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(value, style: Theme.of(context).textTheme.headlineMedium),
      ),
    ],
  );
}
