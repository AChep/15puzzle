import 'dart:async';

import 'package:fifteenpuzzle/widgets/game/format.dart';
import 'package:fifteenpuzzle/widgets/icons/stopwatch.dart';
import 'package:material_ui/material_ui.dart';

class GameStopwatchWidget extends StatefulWidget {
  const GameStopwatchWidget({
    super.key,
    required this.playing,
    required this.elapsed,
  });
  final bool playing;
  final int Function() elapsed;

  @override
  State<GameStopwatchWidget> createState() => _GameStopwatchWidgetState();
}

class _GameStopwatchWidgetState extends State<GameStopwatchWidget> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _updateTimer();
  }

  @override
  void didUpdateWidget(GameStopwatchWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playing != widget.playing) _updateTimer();
  }

  void _updateTimer() {
    _timer?.cancel();
    if (widget.playing) {
      _timer = Timer.periodic(
        const Duration(milliseconds: 100),
        (_) => setState(() {}),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final time = widget.elapsed();
    final label = formatElapsedTime(time);
    final theme = Theme.of(context);
    return AnimatedScale(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      scale: widget.playing ? 1 : .84,
      curve: Curves.easeOut,
      child: Semantics(
        label: 'Elapsed time $label',
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              style: theme.textTheme.displayLarge!.copyWith(
                fontSize: 68,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 16),
            StopwatchIcon(
              size: 24,
              millis: time,
              color: theme.colorScheme.onSurface,
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
