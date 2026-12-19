import 'dart:async';

import 'package:fifteenpuzzle/billing/controller.dart';
import 'package:fifteenpuzzle/widgets/donate/dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:material_ui/material_ui.dart';

final product = ProductDetails(
  id: 'donation_1',
  title: 'Small donation',
  description: 'Support development',
  price: r'$1',
  rawPrice: 1,
  currencyCode: 'USD',
);

PurchaseDetails purchase(
  PurchaseStatus status, {
  String id = 'donation_1',
  bool complete = true,
}) => PurchaseDetails(
  productID: id,
  status: status,
  transactionDate: null,
  verificationData: PurchaseVerificationData(
    localVerificationData: '',
    serverVerificationData: 'token',
    source: 'google_play',
  ),
)..pendingCompletePurchase = complete;

class FakeStore extends Fake implements InAppPurchase {
  final events = StreamController<List<PurchaseDetails>>.broadcast();
  bool available = true;
  bool launch = true;
  bool completionFails = false;
  int purchases = 0;
  int completions = 0;
  int restores = 0;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => events.stream;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async {
    expect(ids, {
      'donation_1',
      'donation_2',
      'donation_5',
      'donation_10',
      'donation_20',
      'donation_50',
    });
    return ProductDetailsResponse(
      productDetails: [product],
      notFoundIDs: ids.difference({product.id}).toList(),
    );
  }

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    purchases++;
    return launch;
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    restores++;
    events.add([purchase(PurchaseStatus.restored, complete: false)]);
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    completions++;
    if (completionFails) throw Exception('Offline');
  }
}

void main() {
  late FakeStore store;
  late BillingController billing;
  late bool verified;
  late int attempts;

  BillingController attach() => BillingController(store, (_) async {
    attempts++;
    return verified;
  });

  Future<void> drain() => Future<void>.delayed(Duration.zero);

  setUp(() {
    store = FakeStore();
    verified = true;
    attempts = 0;
    billing = attach();
  });

  tearDown(() async {
    billing.dispose();
    await store.events.close();
  });

  test('store unavailable and failed launch can be retried', () async {
    store.available = false;
    await billing.load();
    expect(billing.products, isEmpty);
    expect(billing.loading, isFalse);
    store.available = true;
    await billing.load();
    expect(billing.products, [product]);
    store.launch = false;
    await billing.buy(product);
    expect(billing.busy, isFalse);
    store.launch = true;
    await billing.buy(product);
    await billing.buy(product);
    expect(billing.busy, isTrue);
    expect(store.purchases, 2);
  });

  test('empty cancellation and errors release the checkout', () async {
    await billing.load();
    for (final status in [PurchaseStatus.canceled, PurchaseStatus.error]) {
      await billing.buy(product);
      store.events.add([purchase(status, id: '')]);
      await drain();
      expect(billing.busy, isFalse);
      expect(billing.pending(product.id), isFalse);
      expect(billing.message, isNotNull);
    }
    expect(attempts, 0);
    expect(store.completions, 0);
  });

  test('redelivery after restart verifies and finishes only once', () async {
    store.events.add([purchase(PurchaseStatus.pending)]);
    await drain();
    expect(billing.pending(product.id), isTrue);
    expect(attempts, 0);
    expect(store.completions, 0);
    billing.dispose();
    billing = attach();
    store.events.add([purchase(PurchaseStatus.purchased)]);
    store.events.add([purchase(PurchaseStatus.purchased)]);
    await drain();
    expect(attempts, 1);
    expect(store.completions, 1);
    expect(billing.owns(product.id), isTrue);
  });

  test(
    'unrecognized products and rejected receipts cannot be granted',
    () async {
      verified = false;
      store.events.add([
        purchase(PurchaseStatus.purchased, id: 'not_a_donation'),
        purchase(PurchaseStatus.purchased),
      ]);
      await drain();
      expect(attempts, 1);
      expect(billing.canRetry, isTrue);
      expect(store.completions, 0);
      expect(billing.owns(product.id), isFalse);
      verified = true;
      billing.retry();
      await drain();
      expect(attempts, 2);
      expect(store.completions, 1);
      expect(billing.owns(product.id), isTrue);
    },
  );

  test('completion failure remains retryable', () async {
    store.completionFails = true;
    store.events.add([purchase(PurchaseStatus.purchased)]);
    await drain();
    expect(billing.owns(product.id), isFalse);
    expect(billing.canRetry, isTrue);
    store.completionFails = false;
    billing.retry();
    await drain();
    expect(store.completions, 2);
    expect(billing.owns(product.id), isTrue);
    expect(billing.canRetry, isFalse);
  });

  test(
    'restore verifies but does not re-acknowledge an owned purchase',
    () async {
      await billing.restore();
      await drain();
      expect(store.restores, 1);
      expect(attempts, 1);
      expect(store.completions, 0);
      expect(billing.owns(product.id), isTrue);
    },
  );

  test('an earlier restore does not suppress required completion', () async {
    store.events.add([
      purchase(PurchaseStatus.restored, complete: false),
      purchase(PurchaseStatus.purchased),
      purchase(PurchaseStatus.purchased),
    ]);
    await drain();
    expect(store.completions, 1);
    expect(billing.owns(product.id), isTrue);
  });

  testWidgets('checkout supports small screens and large text', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(2),
          ),
          child: DonateDialog(controller: billing),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(r'$1'), findsOneWidget);
  });

  testWidgets('closing the dialog does not interrupt checkout', (tester) async {
    billing.dispose();
    billing = attach();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => DonateDialog(controller: billing),
              ),
              child: const Text('Donate'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Donate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(r'$1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(DonateDialog), findsNothing);
    store.events.add([purchase(PurchaseStatus.purchased)]);
    await tester.pumpAndSettle();
    expect(store.completions, 1);
    expect(billing.owns(product.id), isTrue);
  });
}
