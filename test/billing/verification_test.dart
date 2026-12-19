import 'dart:convert';

import 'package:fifteenpuzzle/billing/scope.dart';
import 'package:fifteenpuzzle/billing/verification.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

const endpoint = 'https://billing.example.com/verify';

PurchaseDetails purchase({
  String source = 'google_play',
  String? purchaseId,
  String token = 'store token',
}) => PurchaseDetails(
  productID: 'donation_10',
  purchaseID: purchaseId,
  transactionDate: null,
  status: PurchaseStatus.purchased,
  verificationData: PurchaseVerificationData(
    localVerificationData: 'device-only data',
    serverVerificationData: token,
    source: source,
  ),
);

void main() {
  testWidgets('the default build has no checkout service', (tester) async {
    await tester.pumpWidget(
      BillingScope(
        child: Builder(
          builder: (context) {
            expect(BillingScope.maybeOf(context), isNull);
            return const SizedBox();
          },
        ),
      ),
    );
  });

  test('checkout requires an explicit HTTPS verification endpoint', () {
    for (final url in [
      '',
      'invalid',
      'http://example.com',
      'https:///verify',
      'https://user:secret@example.com',
      'https://example.com?token=secret',
      'https://example.com#fragment',
    ]) {
      expect(purchaseVerifier(url), isNull);
    }
  });

  test(
    'only store verification data is sent and redirects are disabled',
    () async {
      for (final (source, id) in [
        ('google_play', null),
        ('app_store', 'order'),
      ]) {
        final verify = purchaseVerifier(
          endpoint,
          clientFactory: () => MockClient((request) async {
            expect(request.url, Uri.parse(endpoint));
            expect(request.method, 'POST');
            expect(request.followRedirects, isFalse);
            final fields = {
              'source': source,
              'productId': 'donation_10',
              'purchaseId': id,
            };
            expect(jsonDecode(request.body), {
              ...fields,
              'verificationData': 'store token',
            });
            return http.Response(
              jsonEncode({...fields, 'verified': true}),
              200,
            );
          }),
        )!;
        expect(await verify(purchase(source: source, purchaseId: id)), isTrue);
      }
    },
  );

  test('unknown sources and empty receipts are not transmitted', () async {
    final verify = purchaseVerifier(
      endpoint,
      clientFactory: () => fail('Should not create a client'),
    )!;
    expect(await verify(purchase(source: 'unknown')), isFalse);
    expect(await verify(purchase(token: '')), isFalse);
  });

  test(
    'rejected, malformed, mismatched and non-200 replies fail closed',
    () async {
      const valid = {
        'verified': true,
        'source': 'google_play',
        'productId': 'donation_10',
        'purchaseId': null,
      };
      for (final response in [
        http.Response('invalid JSON', 200),
        http.Response(jsonEncode(valid), 500),
        http.Response(jsonEncode(valid), 302),
        http.Response('{"verified":true}', 200),
        for (final field in [
          {'verified': false},
          {'source': 'app_store'},
          {'productId': 'donation_1'},
          {'purchaseId': 'other'},
        ])
          http.Response(jsonEncode({...valid, ...field}), 200),
      ]) {
        final verify = purchaseVerifier(
          endpoint,
          clientFactory: () => MockClient((_) async => response),
        )!;
        expect(await verify(purchase()), isFalse);
      }
    },
  );
}
