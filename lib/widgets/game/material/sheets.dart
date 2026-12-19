import 'dart:math';

import 'package:fifteenpuzzle/config/ui.dart';
import 'package:fifteenpuzzle/billing/scope.dart';
import 'package:fifteenpuzzle/widgets/donate/dialog.dart';
import 'package:fifteenpuzzle/data/board.dart';
import 'package:fifteenpuzzle/widgets/about/dialog.dart';
import 'package:fifteenpuzzle/widgets/game/board.dart';
import 'package:fifteenpuzzle/widgets/game/material/page.dart';
import 'package:material_ui/material_ui.dart' hide AboutDialog;

Widget createMoreBottomSheet(
  BuildContext context, {
  required ValueChanged<int> call,
  required int currentSize,
  required SettingsController settings,
}) {
  final config = settings.value;

  Widget createBoard({required int size}) => Center(
    child: Column(
      children: <Widget>[
        Container(
          margin: EdgeInsets.all(8.0),
          padding: EdgeInsets.all(4.0),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.black54
                : Colors.black12,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              width: 2,
              color: currentSize == size
                  ? Theme.of(context).colorScheme.primary
                  : Colors.transparent,
            ),
          ),
          child: Semantics(
            button: true,
            selected: currentSize == size,
            label: '${size}x$size',
            child: InkWell(
              onTap: () {
                call(size);
                Navigator.of(context).pop();
              },
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final puzzleSize = min(
                    min(constraints.maxWidth, constraints.maxHeight),
                    96.0,
                  );

                  return Semantics(
                    excludeSemantics: true,
                    child: BoardWidget(
                      board: Board.createNormal(size),
                      onTap: null,
                      showNumbers: false,
                      size: puzzleSize,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        Semantics(
          excludeSemantics: true,
          child: Align(
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('${size}x$size'),
            ),
          ),
        ),
      ],
    ),
  );

  final items = <Widget>[
    SizedBox(height: 16),
    Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(width: 4),
        IconButton(
          tooltip: 'Info',
          icon: const Icon(Icons.info_outline),
          onPressed: () {
            Navigator.of(context).pop();
            showDialog(
              context: context,
              builder: (context) {
                return AboutDialog();
              },
            );
          },
        ),
        if (BillingScope.maybeOf(context) case final billing?)
          IconButton(
            icon: const Icon(Icons.credit_card),
            tooltip: 'Donations',
            onPressed: () {
              Navigator.of(context).pop();
              showDialog<void>(
                context: context,
                builder: (_) => DonateDialog(controller: billing),
              );
            },
          ),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton(
              onPressed: settings.cycleTheme,
              child: Text(
                config.dark == null
                    ? 'System theme'
                    : config.dark == true
                    ? 'Dark theme'
                    : 'Light theme',
              ),
            ),
          ),
        ),
        SizedBox(width: 16),
      ],
    ),
    SizedBox(height: 4),
    Row(
      children: <Widget>[
        SizedBox(width: 8),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: createBoard(size: 3),
          ),
        ),
        Expanded(child: createBoard(size: 4)),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: createBoard(size: 5),
          ),
        ),
        SizedBox(width: 8),
      ],
    ),
    SizedBox(height: 16),
    CheckboxListTile(
      title: const Text('Speed run mode'),

      subtitle: const Text('Reduce animations and switch controls to taps'),
      value: config.speedRun,
      onChanged: (bool? value) {
        settings.setSpeedRun(value ?? false);
      },
    ),
  ];

  return SafeArea(
    top: false,
    child: SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final width = min(
            constraints.maxWidth,
            GameMaterialPage.kMaxBoardSize,
          );

          return Column(
            children: [
              SizedBox(
                width: width,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: items,
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
