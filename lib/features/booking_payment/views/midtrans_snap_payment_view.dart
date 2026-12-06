import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:mobile_app/core/config/api_config.dart';
import 'package:mobile_app/core/services/payment_service.dart';
import 'package:mobile_app/features/booking_payment/viewmodels/booking_payment_viewmodel.dart';
import 'package:mobile_app/features/profil/viewmodels/profil_viewmodel.dart';

/// Layar Snap untuk checkout kedai.
/// Status PAID hanya dikirim setelah backend mengonfirmasi settlement/paid.
class MidtransSnapPaymentView extends StatefulWidget {
  final String redirectUrl;
  final String orderId;
  final String kedaiOrderCode;
  final Widget? nextScreen;

  const MidtransSnapPaymentView({
    super.key,
    required this.redirectUrl,
    required this.orderId,
    required this.kedaiOrderCode,
    this.nextScreen,
  });

  @override
  State<MidtransSnapPaymentView> createState() =>
      _MidtransSnapPaymentViewState();
}

class _MidtransSnapPaymentViewState extends State<MidtransSnapPaymentView>
    with WidgetsBindingObserver {
  late final WebViewController _controller;
  late final PaymentStatusViewModel _paymentViewModel;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _paymentViewModel = PaymentStatusViewModel();
    _controller = WebViewController();
    if (!kIsWeb) {
      _controller
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(NavigationDelegate(
          onNavigationRequest: (request) {
            final lower = request.url.toLowerCase();
            if (_looksLikeSuccessfulFinish(lower)) {
              _checkStatusAndComplete();
            }
            if (lower.contains('example.com') ||
                lower.contains('payment-finish') ||
                lower.startsWith('http://')) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onPageStarted: (url) {
            final lower = url.toLowerCase();
            if (_looksLikeSuccessfulFinish(lower)) {
              _checkStatusAndComplete();
            }
          },
        ));
    }
    _controller.loadRequest(Uri.parse(ApiConfig.resolveUrl(widget.redirectUrl)));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_finishing) {
      _checkStatusAndComplete();
    }
  }

  bool _looksLikeSuccessfulFinish(String url) {
    final lower = url.toLowerCase();
    return lower.contains('status_code=200') ||
        lower.contains('transaction_status=settlement') ||
        lower.contains('transaction_status=capture') ||
        lower.contains('finish') &&
            (lower.contains('success') || lower.contains('status_code=200'));
  }

  Future<bool> _confirmIfSettled() async {
    final result =
        await PaymentService.checkKedaiOrderStatus(widget.kedaiOrderCode);
    final paymentStatus = result?['payment_status']?.toString().toUpperCase();
    if (paymentStatus != 'PAID') return false;
    return _paymentViewModel.confirmKedaiOrderPayment(widget.kedaiOrderCode);
  }

  Future<void> _checkStatusAndComplete() async {
    if (_finishing || !mounted) return;
    _finishing = true;
    final confirmed = await _confirmIfSettled();
    if (!mounted) return;
    if (confirmed) {
      await _paymentViewModel.confirmPayment(widget.kedaiOrderCode);
      ProfilViewModel().loadProfile();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => widget.nextScreen ?? const SizedBox.shrink(),
        ),
      );
    } else {
      _finishing = false;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pembayaran belum berstatus settlement.')),
      );
    }
  }

  Future<bool> _handleClose() async {
    // Ketika Snap ditutup setelah pembayaran, cek status sekali lagi.
    // Jika masih pending, pengguna tetap kembali tanpa mengubah order menjadi PAID.
    if (!_finishing) {
      _finishing = true;
      await _confirmIfSettled();
    }
    return true;
  }

  Future<void> _handleCloseAndPop() async {
    await _handleClose();
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleCloseAndPop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pembayaran Midtrans'),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: _handleCloseAndPop,
          ),
        ),
        body: kIsWeb
            ? Column(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    color: Colors.amber.shade50,
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final uri = Uri.tryParse(
                                  ApiConfig.resolveUrl(widget.redirectUrl));
                              if (uri != null) {
                                await launchUrl(uri,
                                    mode: LaunchMode.externalApplication);
                              }
                            },
                            icon: const Icon(Icons.open_in_new, size: 16),
                            label: const Text('Buka di Tab Baru'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed:
                                _finishing ? null : _checkStatusAndComplete,
                            icon: const Icon(Icons.check_circle_outline,
                                size: 16),
                            label: const Text('Selesai / Cek Status'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: WebViewWidget(controller: _controller)),
                ],
              )
            : WebViewWidget(controller: _controller),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _finishing ? null : _checkStatusAndComplete,
                    child: const Text('Cek Status Pembayaran'),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final uri = Uri.tryParse(widget.redirectUrl);
                    if (uri != null) {
                      await launchUrl(uri,
                          mode: LaunchMode.externalApplication);
                    }
                  },
                  child: const Text('Buka di Browser Luar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
