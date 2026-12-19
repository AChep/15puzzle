import 'package:material_ui/material_ui.dart';

class ChipWidget extends StatelessWidget {
  const ChipWidget({
    super.key,
    required this.text,
    required this.tint,
    required this.size,
    required this.speedRun,
    required this.onPressed,
  });

  final String? text;
  final VoidCallback? onPressed;
  final Color tint;
  final double size;
  final bool speedRun;

  @override
  Widget build(BuildContext context) {
    final compact = size < 48;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(compact ? 4 : 8),
    );
    final color = Color.alphaBlend(tint, Theme.of(context).cardColor);
    final foreground = color.computeLuminance() > .179
        ? Colors.black
        : Colors.white;
    final face = Padding(
      padding: EdgeInsets.all(compact ? 2 : 4),
      child: Material(
        shape: shape,
        color: color,
        elevation: 1,
        surfaceTintColor: Colors.transparent,
        child: text == null
            ? null
            : Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text!,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: size / 3,
                      color: foreground,
                    ),
                  ),
                ),
              ),
      ),
    );
    final press = onPressed;
    if (press == null) return face;
    if (speedRun) {
      return Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => press(),
        child: face,
      );
    }
    return InkWell(onTap: press, customBorder: shape, child: face);
  }
}
