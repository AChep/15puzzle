import 'package:fifteenpuzzle/billing/controller.dart';
import 'package:material_ui/material_ui.dart';

class DonateDialog extends StatefulWidget {
  const DonateDialog({super.key, required this.controller});

  final BillingController controller;

  @override
  State<DonateDialog> createState() => _DonateDialogState();
}

class _DonateDialogState extends State<DonateDialog> {
  @override
  void initState() {
    super.initState();
    widget.controller.load();
  }

  @override
  Widget build(BuildContext context) {
    final billing = widget.controller;
    return ListenableBuilder(
      listenable: billing,
      builder: (context, _) => AlertDialog(
        scrollable: true,
        title: const Text('Donate to me'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (billing.loading)
              const LinearProgressIndicator()
            else if (billing.products.isEmpty) ...[
              const Text('The store is unavailable.'),
              TextButton(onPressed: billing.load, child: const Text('Retry')),
            ] else
              for (final product in billing.products)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(product.title),
                  subtitle: Text(product.description),
                  trailing: billing.owns(product.id)
                      ? const Icon(Icons.check, semanticLabel: 'Purchased')
                      : billing.pending(product.id)
                      ? const Icon(Icons.schedule, semanticLabel: 'Pending')
                      : FilledButton(
                          onPressed: billing.canBuy(product)
                              ? () => billing.buy(product)
                              : null,
                          child: Text(product.price),
                        ),
                ),
            if (billing.message case final message?)
              Semantics(liveRegion: true, child: Text(message)),
            if (billing.canRetry)
              TextButton(
                onPressed: billing.retry,
                child: const Text('Retry verification'),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: billing.busy ? null : billing.restore,
            child: const Text('Restore purchases'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
