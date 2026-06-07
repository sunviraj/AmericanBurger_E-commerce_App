import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:go_router/go_router.dart';

class PaymentWebViewScreen extends StatefulWidget {
  final String initialUrl;
  final String successUrlKeyword;
  final String failUrlKeyword;
  final String cancelUrlKeyword;

  const PaymentWebViewScreen({
    super.key,
    required this.initialUrl,
    this.successUrlKeyword = '/success',
    this.failUrlKeyword = '/fail',
    this.cancelUrlKeyword = '/cancel',
  });

  @override
  State<PaymentWebViewScreen> createState() => _PaymentWebViewScreenState();
}

class _PaymentWebViewScreenState extends State<PaymentWebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            setState(() => _isLoading = true);
            _checkUrl(url);
          },
          onPageFinished: (url) {
            setState(() => _isLoading = false);
            _checkUrl(url);
          },
          onNavigationRequest: (request) {
            if (_checkUrl(request.url)) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.initialUrl));
  }

  bool _checkUrl(String url) {
    debugPrint('Payment URL Check: $url');
    if (url.contains(widget.successUrlKeyword)) {
      context.pop('SUCCESS');
      return true;
    } else if (url.contains(widget.failUrlKeyword)) {
      context.pop('FAIL');
      return true;
    } else if (url.contains(widget.cancelUrlKeyword)) {
      context.pop('CANCEL');
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Secure Payment'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop('CANCEL'),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(child: CircularProgressIndicator(color: Colors.deepOrange)),
        ],
      ),
    );
  }
}
