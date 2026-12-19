import 'dart:math';

import 'package:fifteenpuzzle/data/board.dart';
import 'package:fifteenpuzzle/data/chip.dart';
import 'package:fifteenpuzzle/widgets/game/chip.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:material_ui/material_ui.dart' hide Chip;

class BoardWidget extends StatefulWidget {
  const BoardWidget({
    super.key,
    required this.board,
    required this.size,
    this.showNumbers = true,
    this.isSpeedRunModeEnabled = false,
    this.onTap,
  });

  final Board board;
  final double size;
  final bool showNumbers;
  final ValueChanged<Point<int>>? onTap;
  final bool isSpeedRunModeEnabled;

  @override
  State<BoardWidget> createState() => _BoardWidgetState();
}

Offset _offset(Point<int> p) => Offset(p.x.toDouble(), p.y.toDouble());

class _BoardWidgetState extends State<BoardWidget>
    with SingleTickerProviderStateMixin {
  static const _slide = Cubic(.175, .885, .32, 1.125);
  late final _motion = AnimationController(vsync: this, value: 1);
  List<Offset> _from = const [];
  bool _reduceMotion = false;
  _Drag? _drag;

  double get _cell => widget.size / widget.board.size;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) _motion.value = 1;
  }

  @override
  void didUpdateWidget(BoardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.board;
    if (old.size != widget.board.size) {
      _drag = null;
      _from = const [];
      _motion.value = 1;
    } else if (old != widget.board ||
        (_drag != null &&
            (oldWidget.size != widget.size ||
                oldWidget.isSpeedRunModeEnabled !=
                    widget.isSpeedRunModeEnabled))) {
      _animateFrom(old);
    }
  }

  // Positions are in board cells, independent of window size. Capture the
  // visible positions before interrupting a slide or releasing a drag.
  void _animateFrom(Board board) {
    final positions = [for (final chip in board.chips) _visual(chip).position];
    _drag = null;
    _from = positions;
    if (_reduceMotion) {
      _motion.value = 1;
      return;
    }
    _motion.duration = Duration(
      milliseconds: widget.isSpeedRunModeEnabled ? 210 : 350,
    );
    _motion.forward(from: 0);
  }

  ({Offset position, double scale}) _visual(Chip chip) {
    final end = _offset(chip.currentPoint);
    final drag = _drag;
    if (drag != null && drag.tiles.contains(chip.number)) {
      return (position: end + drag.direction * drag.progress, scale: 1);
    }
    final t = _motion.value;
    if (t == 1 || _from.isEmpty) return (position: end, scale: 1);
    final start = _from[chip.number];
    if (start.dx != end.dx && start.dy != end.dy) {
      // A shuffle can teleport a tile between rows and columns.
      return (position: t < .5 ? start : end, scale: cos(pi * t).abs());
    }
    return (position: Offset.lerp(start, end, _slide.transform(t))!, scale: 1);
  }

  void _start(DragStartDetails details) {
    if (_cell <= 0) return;
    final board = widget.board;
    final point = Point(
      (details.localPosition.dx / _cell).floor(),
      (details.localPosition.dy / _cell).floor(),
    );
    final group = board.slidingChips(point).map((c) => c.number).toSet();
    if (group.isEmpty) return;
    _drag = _Drag(point, _offset(board.destination(point) - point), group);
  }

  void _update(DragUpdateDetails details) {
    final drag = _drag;
    if (drag == null || _cell <= 0) return;
    setState(() {
      drag.progress = (drag.progress + drag.project(details.delta) / _cell)
          .clamp(0.0, 1.0);
    });
  }

  void _finish([DragEndDetails? details]) {
    final drag = _drag;
    if (drag == null) return;
    if (details != null && _cell > 0) {
      final velocity = drag.project(details.velocity.pixelsPerSecond);
      if (drag.progress + _flingOffset(velocity) / _cell >= .5) {
        widget.onTap?.call(drag.origin);
      }
    }
    // Also return to the board if the gesture is canceled or rejected.
    setState(() => _animateFrom(widget.board));
  }

  // Preserve the original fling distance and half-cell commit threshold.
  static double _flingOffset(double velocity) {
    if (velocity == 0) return 0;
    const friction = .015 * .84 * 61774.04968;
    final deceleration = log(.35 * velocity.abs() / friction);
    final duration = exp(deceleration / (log(.78) / log(.9) - 1));
    return velocity * duration / 3.065;
  }

  @override
  Widget build(BuildContext context) {
    final board = widget.board;
    final blank = board.blank;
    final draggable = widget.onTap != null && !widget.isSpeedRunModeEnabled;
    return SizedBox.square(
      dimension: widget.size,
      // A recognized pan can receive onPanEnd even on pointer cancellation.
      child: Listener(
        onPointerCancel: (_) => _finish(),
        child: GestureDetector(
          excludeFromSemantics: true,
          dragStartBehavior: DragStartBehavior.down,
          onPanStart: draggable ? _start : null,
          onPanUpdate: draggable ? _update : null,
          onPanEnd: draggable ? _finish : null,
          onPanCancel: draggable ? _finish : null,
          child: AnimatedBuilder(
            animation: _motion,
            builder: (context, _) => Stack(
              children: [
                Positioned(
                  left: blank.x * _cell,
                  top: blank.y * _cell,
                  width: _cell,
                  height: _cell,
                  child: Semantics(
                    container: true,
                    sortKey: _order(blank),
                    label: 'Blank space, ${_location(blank)}',
                    child: const SizedBox.expand(),
                  ),
                ),
                for (final chip in board.chips) _tile(chip),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _location(Point<int> p) => 'row ${p.y + 1}, column ${p.x + 1}';
  OrdinalSortKey _order(Point<int> p) =>
      OrdinalSortKey((p.y * widget.board.size + p.x).toDouble());

  Widget _tile(Chip chip) {
    final visual = _visual(chip);
    final point = chip.currentPoint;
    final correct = point == chip.targetPoint;
    final distance = (visual.position - _offset(chip.targetPoint)).distance;
    final hue = 360 * chip.number / widget.board.chips.length;
    final tint = HSLColor.fromAHSL(1 - min(1, distance), hue, .7, .5).toColor();
    final onTap = widget.onTap;
    void activate() => onTap?.call(point);
    return Positioned(
      key: ValueKey(chip.number),
      width: _cell,
      height: _cell,
      left: visual.position.dx * _cell,
      top: visual.position.dy * _cell,
      child: Transform.scale(
        scale: visual.scale,
        child: Semantics(
          container: true,
          sortKey: _order(point),
          excludeSemantics: true,
          button: onTap != null,
          label:
              'Tile ${chip.number + 1}, ${_location(point)}${correct ? ', in place' : ''}',
          onTap: onTap == null ? null : activate,
          child: ChipWidget(
            text: widget.showNumbers ? '${chip.number + 1}' : null,
            tint: tint,
            size: _cell,
            speedRun: widget.isSpeedRunModeEnabled,
            onPressed: onTap == null ? null : activate,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }
}

class _Drag {
  _Drag(this.origin, this.direction, this.tiles);
  final Point<int> origin;
  final Offset direction;
  final Set<int> tiles;
  double progress = 0;
  double project(Offset delta) =>
      delta.dx * direction.dx + delta.dy * direction.dy;
}
