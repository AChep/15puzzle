import 'package:material_ui/material_ui.dart';

class AppIcon extends StatelessWidget {
  final double? size;

  const AppIcon({super.key, this.size});

  @override
  Widget build(BuildContext context) {
    final size = this.size ?? IconTheme.of(context).size;
    return Semantics(
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: Material(
          shape: CircleBorder(),
          elevation: 4.0,
          color: Colors.blue,
          child: Center(
            child: Text(
              '15',
              textScaler: TextScaler.noScaling,
              style: Theme.of(context).primaryTextTheme.bodyLarge!.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14.0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
