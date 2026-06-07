import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class BkashService {
  // TODO: The User must replace these with their Live Merchant Strings
  static const String appKey = 'YOUR_APP_KEY_HERE';
  static const String appSecret = 'YOUR_APP_SECRET_HERE';
  static const String username = 'YOUR_USERNAME_HERE';
  static const String password = 'YOUR_PASSWORD_HERE';
  
  // Base URLs (Switch to https://checkout.pay.bka.sh/v1.2.0-beta for LIVE)
  static const String baseUrl = 'https://tokenized.sandbox.bka.sh/v1.2.0-beta';
  static const String createPaymentPath = '/tokenized/checkout/create';
  static const String executePaymentPath = '/tokenized/checkout/execute';
  static const String grantTokenPath = '/tokenized/checkout/token/grant';

  String? _idToken;

  Future<String?> grantToken() async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl$grantTokenPath'),
        headers: {
          'Content-Type': 'application/json',
          'username': username,
          'password': password,
        },
        body: jsonEncode({
          'app_key': appKey,
          'app_secret': appSecret,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _idToken = data['id_token'];
        return _idToken;
      } else {
        debugPrint('bKash Grant Token failed: ${response.body}');
        return null; // Failed
      }
    } catch (e) {
      debugPrint('bKash Error granting token: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> createPayment(double amount, String orderReference) async {
    if (_idToken == null) {
      final token = await grantToken();
      if (token == null) return null;
    }

    try {
      final response = await http.post(
        Uri.parse('$baseUrl$createPaymentPath'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': _idToken!,
          'X-APP-Key': appKey,
        },
        body: jsonEncode({
          'mode': '0011',
          'payerReference': ' ',
          'callbackURL': 'https://americanburger.web.app/bkash_callback',
          'amount': amount.toStringAsFixed(2),
          'currency': 'BDT',
          'intent': 'sale',
          'merchantInvoiceNumber': orderReference,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body); // Will contain 'bkashURL'
      } else {
        debugPrint('bKash Create Payment failed: ${response.body}');
        return null;
      }
    } catch (e) {
      debugPrint('bKash Error creating payment: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> executePayment(String paymentID) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl$executePaymentPath'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': _idToken!,
          'X-APP-Key': appKey,
        },
        body: jsonEncode({
          'paymentID': paymentID,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        debugPrint('bKash Execute Payment failed: ${response.body}');
        return null;
      }
    } catch (e) {
      debugPrint('bKash Error executing payment: $e');
      return null;
    }
  }
}
