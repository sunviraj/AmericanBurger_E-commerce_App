import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../data/bkash_service.dart';

class BkashPaymentScreen extends StatefulWidget {
  final String bkashUrl;
  final String paymentId;

  const BkashPaymentScreen({
    super.key,
    required this.bkashUrl,
    required this.paymentId,
  });

  @override
  State<BkashPaymentScreen> createState() => _BkashPaymentScreenState();
}

class _BkashPaymentScreenState extends State<BkashPaymentScreen> {
  late final WebViewController _controller;
  final BkashService _bkashService = BkashService();

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) {
            // bKash redirects to the callbackURL passing status query parameters
            if (request.url.startsWith('https://americanburger.web.app/bkash_callback')) {
              _handleRedirect(request.url);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.bkashUrl));
  }

  Future<void> _handleRedirect(String url) async {
    final uri = Uri.parse(url);
    final status = uri.queryParameters['status'];
    final paymentId = uri.queryParameters['paymentID'];

    if (status == 'success' && paymentId != null) {
      // Finalize the payment
      final executeResult = await _bkashService.executePayment(paymentId);
      
      if (executeResult != null && (executeResult['statusCode'] == '0000' || executeResult['transactionStatus'] == 'Completed')) {
        if (mounted) Navigator.pop(context, true); // Payment successful
      } else {
        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment Execution Failed.')));
           Navigator.pop(context, false);
        }
      }
    } else {
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment Cancelled or Failed.')));
         Navigator.pop(context, false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('bKash Payment'),
        backgroundColor: Colors.pink,
        foregroundColor: Colors.white,
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
