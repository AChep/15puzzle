import 'dart:async';

import 'package:fifteenpuzzle/data/store.dart';
import 'package:flutter/widgets.dart';
import 'package:fifteenpuzzle/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _SlowStore implements GameStore {
  final loading = Completer<SavedState>();
  int writes = 0;
  @override
  Future<SavedState> load(int now) => loading.future;
  @override
  Future<void> save(SavedState state, int now) async {
    writes++;
  }
}

void main() {
  testWidgets('a lifecycle event during load cannot overwrite progress', (
    tester,
  ) async {
    final store = _SlowStore();
    await tester.pumpWidget(app.FifteenApp(store: store));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpWidget(const SizedBox());
    store.loading.complete(defaults());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(store.writes, 0);
  });

  testWidgets('unreadable preferences leave offline play available', (
    tester,
  ) async {
    final store = _SlowStore();
    await tester.pumpWidget(app.FifteenApp(store: store));
    store.loading.completeError(StateError('storage denied'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Play'));
    await tester.pump();
    expect(find.byTooltip('Stop'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox());
    expect(store.writes, 0);
  });

  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );
  testWidgets('offline launch, settings and about sheet', (tester) async {
    SharedPreferences.setMockInitialValues({});
    app.main();
    await tester.pumpAndSettle();
    expect(find.text('15'), findsWidgets);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Speed run mode'), findsOneWidget);
    expect(find.bySemanticsLabel('Donations'), findsNothing);
    await tester.tap(find.byTooltip('Info'));
    await tester.pumpAndSettle();
    expect(find.text('Join development'), findsOneWidget);
  });

  testWidgets('responsive layout, large text and theme cycling', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({});
    app.main();
    for (final size in const [
      Size(320, 568),
      Size(568, 320),
      Size(1000, 720),
      Size(280, 400),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(find.byTooltip('Play').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    for (final label in ['System theme', 'Dark theme', 'Light theme']) {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(find.text('System theme'), findsOneWidget);
    await tester.ensureVisible(find.text('5x5'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
