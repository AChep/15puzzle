import 'dart:convert';

import 'package:http/http.dart' as http;

import 'controller.dart';

/// The server validates the token or signed receipt with the store and records
/// the transaction idempotently. Store credentials never belong in the client.
PurchaseVerifier? purchaseVerifier(
  String url, {
  http.Client Function() clientFactory = http.Client.new,
}) {
  final endpoint = Uri.tryParse(url);
  if (endpoint == null ||
      endpoint.scheme != 'https' ||
      endpoint.host.isEmpty ||
      endpoint.userInfo.isNotEmpty ||
      endpoint.hasQuery ||
      endpoint.hasFragment) {
    return null;
  }

  return (purchase) async {
    final data = purchase.verificationData;
    if (!donationIds.contains(purchase.productID) ||
        !const {'google_play', 'app_store'}.contains(data.source) ||
        data.serverVerificationData.isEmpty) {
      return false;
    }
    final request = http.Request('POST', endpoint)
      ..followRedirects = false
      ..headers['content-type'] = 'application/json'
      ..body = jsonEncode({
        'source': data.source,
        'productId': purchase.productID,
        'purchaseId': purchase.purchaseID,
        'verificationData': data.serverVerificationData,
      });

    final client = clientFactory();
    try {
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return false;
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      return switch (body) {
        {
          'verified': true,
          'source': final source,
          'productId': final productId,
          'purchaseId': final purchaseId,
        } =>
          source == data.source &&
              productId == purchase.productID &&
              purchaseId == purchase.purchaseID,
        _ => false,
      };
    } on FormatException {
      return false;
    } finally {
      client.close();
    }
  };
}
