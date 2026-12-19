import 'dart:async';

import 'package:fifteenpuzzle/billing/controller.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

class _Play extends Fake implements InAppPurchaseAndroidPlatformAddition {
  int queries = 0;
  List<GooglePlayPurchaseDetails> history = [];
  bool offline = false;

  @override
  Future<QueryPurchaseDetailsResponse> queryPastPurchases({
    String? applicationUserName,
  }) async {
    queries++;
    if (offline) throw Exception('Disconnected');
    return QueryPurchaseDetailsResponse(pastPurchases: history);
  }
}

class _Store extends Fake implements InAppPurchase {
  final events = StreamController<List<PurchaseDetails>>.broadcast();
  bool available = true;
  int availabilityChecks = 0;
  int completions = 0;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => events.stream;

  @override
  Future<bool> isAvailable() async {
    availabilityChecks++;
    return available;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    completions++;
  }
}

GooglePlayPurchaseDetails _purchase({
  bool pending = false,
  bool acknowledged = false,
  String id = 'donation_1',
}) => GooglePlayPurchaseDetails.fromPurchase(
  PurchaseWrapper(
    orderId: 'order',
    packageName: 'com.artemchep.fifteenpuzzle',
    purchaseTime: 12345,
    purchaseToken: 'token',
    signature: 'signature',
    products: [id],
    isAutoRenewing: false,
    originalJson: '{}',
    isAcknowledged: acknowledged,
    purchaseState: pending
        ? PurchaseStateWrapper.pending
        : PurchaseStateWrapper.purchased,
  ),
).single;

Future<void> _resume(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pump();
}

void main() {
  late _Store store;
  late _Play play;
  late BillingController controller;
  late int verifications;

  Future<bool> verify(PurchaseDetails purchase) async {
    verifications++;
    return true;
  }

  setUp(() {
    store = _Store();
    play = _Play();
    verifications = 0;
  });
  tearDown(() async {
    controller.dispose();
    await store.events.close();
  });

  testWidgets('startup recovers a missed Play purchase exactly once', (
    tester,
  ) async {
    play.history = [_purchase(), _purchase()];
    controller = BillingController(store, verify, android: play);
    await tester.pump();
    expect(play.queries, 1);
    expect(controller.owns('donation_1'), isTrue);
    final message = controller.message;
    store.events.add([_purchase()]);
    await _resume(tester);
    expect(play.queries, 2);
    expect(verifications, 1);
    expect(store.completions, 1);
    expect(controller.message, message);
  });

  testWidgets('resume recovers only newly settled, unacknowledged payments', (
    tester,
  ) async {
    play.history = [
      _purchase(pending: true),
      _purchase(acknowledged: true),
      _purchase(id: 'other'),
    ];
    controller = BillingController(store, verify, android: play);
    await tester.pump();
    expect(verifications, 0);
    expect(store.completions, 0);
    expect(controller.message, isNull);
    play.history = [_purchase()];
    await _resume(tester);
    expect(verifications, 1);
    expect(store.completions, 1);
  });

  testWidgets('unavailable and offline Play leave the session unchanged', (
    tester,
  ) async {
    store.available = false;
    controller = BillingController(store, verify, android: play);
    await tester.pump();
    expect(play.queries, 0);
    store.available = true;
    play.offline = true;
    await _resume(tester);
    expect(play.queries, 1);
    expect(verifications, 0);
    expect(store.completions, 0);
    expect(controller.message, isNull);
    expect(controller.busy, isFalse);
  });

  testWidgets('no Android adapter means no startup or resume queries', (
    tester,
  ) async {
    controller = BillingController(store, verify);
    await tester.pump();
    await _resume(tester);
    expect(store.availabilityChecks, 0);
    expect(verifications, 0);
  });
}
