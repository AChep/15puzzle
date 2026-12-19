import 'package:material_ui/material_ui.dart';

class GamePlayStopButton extends StatelessWidget {
  const GamePlayStopButton({
    super.key,
    required this.isPlaying,
    required this.onTap,
  });

  final bool isPlaying;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FloatingActionButton(
      shape: const CircleBorder(),
      tooltip: isPlaying ? 'Stop' : 'Play',
      onPressed: onTap,
      backgroundColor: isPlaying
          ? colors.surfaceContainerHighest
          : colors.secondary,
      foregroundColor: isPlaying ? colors.onSurface : colors.onSecondary,
      child: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 140),
        transitionBuilder: (child, animation) => RotationTransition(
          turns: Tween<double>(begin: -.25, end: 0).animate(animation),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: Icon(
          isPlaying ? Icons.stop : Icons.play_arrow,
          key: ValueKey(isPlaying),
        ),
      ),
    );
  }
}
