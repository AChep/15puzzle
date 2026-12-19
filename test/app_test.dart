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

  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );
  testWidgets('offline launch, settings and about sheet', (tester) async {
    SharedPreferences.setMockInitialValues({});
    app.main();
    await tester.pumpAndSettle();
    expect(find.text('15'), findsWidgets);
    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Speed run mode'), findsOneWidget);
    expect(find.bySemanticsLabel('Donations'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Info'));
    await tester.pumpAndSettle();
    expect(find.text('Join development'), findsOneWidget);
  });
}
