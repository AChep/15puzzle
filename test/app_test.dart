import 'package:fifteenpuzzle/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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
