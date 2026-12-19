import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

const donationIds = {
  'donation_1',
  'donation_2',
  'donation_5',
  'donation_10',
  'donation_20',
  'donation_50',
};

typedef PurchaseVerifier = Future<bool> Function(PurchaseDetails);

/// Owns the store subscription even when the donation dialog is closed.
class BillingController extends ChangeNotifier {
  BillingController(
    this._store,
    this._verify, {
    InAppPurchaseAndroidPlatformAddition? android,
  }) {
    _subscription = _store.purchaseStream.listen(
      _enqueue,
      onError: (Object _) {
        _requested = null;
        _report('Store connection lost. Try restoring your purchases.');
      },
    );
    if (android != null) {
      void recover() => unawaited(_recover(android));
      _lifecycle = AppLifecycleListener(onResume: recover);
      recover();
    }
  }

  AppLifecycleListener? _lifecycle;
  bool _recovering = false;
  final InAppPurchase _store;
  final PurchaseVerifier _verify;
  late final StreamSubscription<List<PurchaseDetails>> _subscription;
  Future<void> _updates = Future.value();
  final _completed = <(String, String, String, bool)>{};
  final _owned = <String>{};
  final _pending = <String>{};
  final _retry = <String, PurchaseDetails>{};
  bool _disposed = false;
  String? _requested;
  bool _restoring = false;
  bool _loading = false;
  List<ProductDetails> _products = const [];
  String? _message;

  bool get loading => _loading;
  bool get busy => _requested != null || _restoring;
  List<ProductDetails> get products => _products;
  String? get message => _message;
  bool get canRetry => _retry.isNotEmpty;
  bool owns(String id) => _owned.contains(id);
  bool pending(String id) => _pending.contains(id) || _requested == id;

  bool canBuy(ProductDetails product) =>
      !_disposed &&
      !busy &&
      _products.contains(product) &&
      !owns(product.id) &&
      !pending(product.id) &&
      !_retry.containsKey(product.id);

  void _report(String? message) {
    _message = message;
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    if (_loading || _disposed) return;
    _loading = true;
    notifyListeners();
    try {
      if (!await _store.isAvailable()) {
        _products = const [];
        return;
      }
      final response = await _store.queryProductDetails(donationIds);
      final items = {for (final item in response.productDetails) item.id: item};
      _products = List.unmodifiable(
        donationIds.map((id) => items[id]).nonNulls,
      );
    } catch (_) {
      _products = const [];
    } finally {
      _loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> buy(ProductDetails product) async {
    final id = product.id;
    if (!canBuy(product)) return;
    _requested = id;
    _report(null);
    try {
      if (await _store.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      )) {
        return;
      }
    } catch (_) {
      // Both a failed launch and a false result leave the product available.
    }
    if (_requested == id) {
      _requested = null;
      _report('Could not start this purchase. Please try again.');
    }
  }

  // A payment can finish while the app is closed. Query Play directly because
  // restorePurchases labels even pending Android payments as restored.
  Future<void> _recover(InAppPurchaseAndroidPlatformAddition android) async {
    if (_recovering || _restoring || _disposed) return;
    _recovering = true;
    try {
      if (!await _store.isAvailable() || _disposed) return;
      final history = await android.queryPastPurchases();
      if (_disposed || history.error != null) return;
      _enqueue([
        for (final purchase in history.pastPurchases)
          if (purchase.status == PurchaseStatus.purchased &&
              purchase.pendingCompletePurchase &&
              donationIds.contains(purchase.productID))
            purchase,
      ]);
    } on Exception {
      // Retry silently on the next resume. Manual restore remains available.
    } finally {
      _recovering = false;
    }
  }

  Future<void> restore() async {
    if (_disposed || busy) return;
    _restoring = true;
    _report(null);
    try {
      await _store.restorePurchases();
      _message ??= 'Restore requested. Purchases appear after verification.';
    } catch (_) {
      _message = 'Could not restore purchases. Please try again.';
    } finally {
      _restoring = false;
      if (!_disposed) notifyListeners();
    }
  }

  void retry() {
    final failed = _retry.values.toList();
    _retry.clear();
    _enqueue(failed);
  }

  // Process batches and retries in order. A redelivery can arrive while
  // verification or store completion is still in flight.
  void _enqueue(List<PurchaseDetails> batch) {
    _updates = _updates.then((_) async {
      for (final purchase in batch) {
        if (_disposed) return;
        await _process(purchase);
      }
    });
  }

  Future<void> _process(PurchaseDetails purchase) async {
    final id = purchase.productID;
    // Google Play may omit the product ID when the user cancels.
    if (id == _requested || id.isEmpty) _requested = null;
    if (id.isNotEmpty && !donationIds.contains(id)) return;
    _pending.remove(id);
    switch (purchase.status) {
      case PurchaseStatus.error:
        _report('Purchase failed. Please try again.');
        return;
      case PurchaseStatus.canceled:
        _report('Purchase canceled.');
        return;
      case PurchaseStatus.pending:
        _pending.add(id);
        _report('Payment pending. You can close this dialog.');
        return;
      case PurchaseStatus.purchased:
      case PurchaseStatus.restored:
        if (id.isEmpty) {
          _report('No purchase details were received.');
          return;
        }
    }

    final data = purchase.verificationData;
    // Google Play may not supply an order ID. StoreKit can reissue the
    // signed payload for the same transaction. A restored event can precede
    // a purchased event that still needs completion.
    final transaction = data.source == 'app_store'
        ? purchase.purchaseID ?? data.serverVerificationData
        : data.serverVerificationData;
    final key = (
      data.source,
      id,
      transaction,
      purchase.pendingCompletePurchase,
    );
    if (_completed.contains(key)) return;

    _pending.add(id);
    _report('Verifying purchase…');
    try {
      if (!await _verify(purchase)) {
        _retry[id] = purchase;
        _message = 'Could not verify this purchase.';
        return;
      }
      if (_disposed) return;
      if (purchase.pendingCompletePurchase) {
        await _store.completePurchase(purchase);
      }
      _completed.add(key);
      _owned.add(id);
      _retry.remove(id);
      _message = purchase.status == PurchaseStatus.restored
          ? 'Purchase restored.'
          : 'Thank you for your support!';
    } catch (_) {
      _retry[id] = purchase;
      _message = 'Could not finish this purchase.';
    } finally {
      _pending.remove(id);
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _lifecycle?.dispose();
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
