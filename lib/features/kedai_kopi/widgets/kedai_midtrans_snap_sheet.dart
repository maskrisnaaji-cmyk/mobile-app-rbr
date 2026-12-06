import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:mobile_app/core/config/api_config.dart';
import 'package:mobile_app/core/services/payment_service.dart';
import 'package:mobile_app/core/theme/colors.dart';
import 'package:mobile_app/features/booking_payment/viewmodels/booking_payment_viewmodel.dart';
import 'package:mobile_app/features/profil/viewmodels/profil_viewmodel.dart';

/// Membuka Pop-Up Modal Bottom Sheet Midtrans Snap khusus alur Kedai Kopi.
/// Mengembalikan map `{'paid': true, 'payment_method': ...}` jika pembayaran berhasil diverifikasi lunas.
Future<Map<String, dynamic>?> showKedaiMidtransSnapSheet({
  required BuildContext context,
  required String redirectUrl,
  required String orderId,
  required String kedaiOrderCode,
  Future<Map<String, dynamic>?> Function()? onCheckStatus,
}) {
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    enableDrag: false,
    isDismissible: false,
    backgroundColor: const Color(0xFFFFFDF9),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => KedaiMidtransSnapSheet(
      redirectUrl: redirectUrl,
      orderId: orderId,
      kedaiOrderCode: kedaiOrderCode,
      onCheckStatus: onCheckStatus,
    ),
  );
}

class KedaiMidtransSnapSheet extends StatefulWidget {
  final String redirectUrl;
  final String orderId;
  final String kedaiOrderCode;
  final Future<Map<String, dynamic>?> Function()? onCheckStatus;

  const KedaiMidtransSnapSheet({
    super.key,
    required this.redirectUrl,
    required this.orderId,
    required this.kedaiOrderCode,
    this.onCheckStatus,
  });

  @override
  State<KedaiMidtransSnapSheet> createState() => _KedaiMidtransSnapSheetState();
}

class _KedaiMidtransSnapSheetState extends State<KedaiMidtransSnapSheet>
    with WidgetsBindingObserver {
  late final WebViewController _controller;
  late final PaymentStatusViewModel _paymentViewModel;
  bool _finishing = false;
  bool _isChecking = false;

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

  String? _confirmedPaymentMethod;

  Future<bool> _confirmIfSettled() async {
    if (widget.onCheckStatus != null) {
      final result = await widget.onCheckStatus!();
      final isPaid = result?['is_paid'] == true ||
          result?['paid'] == true ||
          result?['payment_status']?.toString().toUpperCase() == 'PAID' ||
          result?['transaction_status']?.toString().toLowerCase() ==
              'settlement';
      if (!isPaid) return false;
      final method = result?['payment_method']?.toString().trim();
      _confirmedPaymentMethod =
          (method != null && method.isNotEmpty) ? method : 'Midtrans';
      return true;
    }
    final result =
        await PaymentService.checkKedaiOrderStatus(widget.kedaiOrderCode);
    final paymentStatus = result?['payment_status']?.toString().toUpperCase();
    if (paymentStatus != 'PAID') return false;
    _confirmedPaymentMethod = result?['payment_method']?.toString() ??
        result?['data']?['payment_method']?.toString();
    return _paymentViewModel.confirmKedaiOrderPayment(widget.kedaiOrderCode);
  }

  Future<void> _checkStatusAndComplete() async {
    if (_finishing || _isChecking || !mounted) return;
    setState(() => _isChecking = true);
    _finishing = true;
    try {
      final confirmed = await _confirmIfSettled();
      if (!mounted) return;
      if (confirmed) {
        ProfilViewModel().loadProfile();
        Navigator.of(context).pop(<String, dynamic>{
          'paid': true,
          'payment_method': _confirmedPaymentMethod,
        });
      } else {
        _finishing = false;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pembayaran belum berstatus settlement.'),
          ),
        );
      }
    } catch (e) {
      _finishing = false;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memeriksa status pembayaran: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  Future<void> _handleClose() async {
    if (!_finishing) {
      _finishing = true;
      final confirmed = await _confirmIfSettled();
      if (!mounted) return;
      if (confirmed) {
        Navigator.of(context).pop(true);
        return;
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final sheetHeight = MediaQuery.of(context).size.height * 0.88;

    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleClose();
      },
      child: SizedBox(
        height: sheetHeight,
        child: Column(
          children: [
            // ── Header Pop-Up ─────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pembayaran Midtrans',
                    style: GoogleFonts.notoSerif(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.maroon,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: AppColors.darkText),
                    onPressed: _handleClose,
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.lightBorder),
            if (kIsWeb)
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
                        onPressed: (_finishing || _isChecking)
                            ? null
                            : _checkStatusAndComplete,
                        icon:
                            const Icon(Icons.check_circle_outline, size: 16),
                        label: const Text('Selesai / Cek Status'),
                      ),
                    ),
                  ],
                ),
              ),
            // ── Konten Tengah: WebView Midtrans Snap ──────────────────────
            Expanded(
              child: WebViewWidget(controller: _controller),
            ),
            // ── Footer Pop-Up ─────────────────────────────────────────────
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: (_finishing || _isChecking)
                            ? null
                            : _checkStatusAndComplete,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.maroon,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Saya Sudah Bayar • Cek Status'),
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
          ],
        ),
      ),
    );
  }
}
