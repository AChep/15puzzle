import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'controller.dart';
import 'verification.dart';

/// Place above the navigator so every route uses the same store subscription.
class BillingScope extends StatefulWidget {
  const BillingScope({super.key, required this.child});

  final Widget child;

  static BillingController? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<_BillingScopeState>()?._controller;

  @override
  State<BillingScope> createState() => _BillingScopeState();
}

class _BillingScopeState extends State<BillingScope> {
  final BillingController? _controller = _connect();

  static BillingController? _connect() {
    if (kIsWeb) return null;
    final supported =
        defaultTargetPlatform == TargetPlatform.iOS ||
        (defaultTargetPlatform == TargetPlatform.android &&
            appFlavor == 'playstore');
    if (!supported) return null;
    final verify = purchaseVerifier(
      const String.fromEnvironment('PURCHASE_VERIFICATION_URL'),
    );
    if (verify == null) return null;
    try {
      return BillingController(InAppPurchase.instance, verify);
    } on Exception {
      // A store plugin failure should not prevent starting an offline game.
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
}
