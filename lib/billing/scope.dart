import 'package:flutter/widgets.dart';

import 'controller.dart';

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
  // Keep checkout disabled until a verification service has been configured.
  final BillingController? _controller = null;

  @override
  Widget build(BuildContext context) => widget.child;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
}
