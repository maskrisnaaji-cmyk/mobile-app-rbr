import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_app/core/config/api_config.dart';
import 'package:mobile_app/core/services/payment_service.dart';
import 'package:mobile_app/features/kedai_kopi/models/cart_item_model.dart';
import 'package:mobile_app/core/theme/colors.dart';
import 'package:mobile_app/features/home/views/main_screen.dart';

class StrukPembayaranView extends StatefulWidget {
  final List<CartItem> cartItems;
  final int? totalPrice;
  final int? subtotal;
  final String orderNumber;
  final String? orderCode;
  final String paymentMethod;
  final String tableName;
  final String? transactionTime;
  final String? vaNumber;
  final String? billerCode;
  final String? billKey;
  final String? transactionStatus;

  const StrukPembayaranView({
    super.key,
    this.cartItems = const [],
    this.totalPrice,
    this.subtotal,
    this.orderNumber = '#ORD-9042',
    this.orderCode,
    this.paymentMethod = 'QRIS (INSTAN)',
    this.tableName = 'Meja No. 04 (Dine-In)',
    this.transactionTime,
    this.vaNumber,
    this.billerCode,
    this.billKey,
    this.transactionStatus,
  });

  @override
  State<StrukPembayaranView> createState() => _StrukPembayaranViewState();
}

class _StrukPembayaranViewState extends State<StrukPembayaranView>
    with WidgetsBindingObserver {
  late List<CartItem> _cartItems;
  int? _totalPrice;
  late String _paymentMethod;
  late String _tableName;
  late String _displayOrderNumber;
  String? _transactionTime;
  String? _paymentStatus;
  String? _kitchenStatus;
  bool _isFetchingDetail = false;
  Timer? _syncTimer;
  int _pollAttempts = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cartItems = widget.cartItems;
    _totalPrice = widget.totalPrice;
    _paymentMethod = widget.paymentMethod;
    _tableName = widget.tableName;
    _displayOrderNumber = widget.orderNumber;
    _transactionTime = _formatTransactionTime(widget.transactionTime);
    _paymentStatus = _normalizePaymentStatus(widget.transactionStatus);
    _fetchOrderDetailWithRetry();
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      final code = _cleanOrderCode;
      if (code.isNotEmpty && code != 'ORD-9042') {
        _fetchOrderDetail(code);
      }
    }
  }

  String get _cleanOrderCode {
    final preferred = (widget.orderCode ?? '').trim();
    final raw = preferred.isNotEmpty ? preferred : widget.orderNumber.trim();
    return raw.startsWith('#') ? raw.substring(1).trim() : raw;
  }

  /// Normalisasi kolom status pembayaran (dipisahkan dari status pesanan dapur).
  String? _normalizePaymentStatus(dynamic raw, {bool? isPaidFlag}) {
    if (isPaidFlag == true) return 'settlement';
    final normalized = (raw ?? '').toString().trim().toLowerCase();
    if (normalized.isEmpty) return null;
    switch (normalized) {
      case 'paid':
      case 'settlement':
      case 'capture':
      case 'lunas':
        return 'settlement';
      case 'pending':
      case 'unpaid':
      case 'menunggu':
      case 'menunggu pembayaran':
        return 'pending';
      case 'expire':
      case 'expired':
        return 'expire';
      case 'cancel':
      case 'cancelled':
      case 'deny':
      case 'failed':
        return 'cancel';
      default:
        // Abaikan status pesanan dapur (mis. preparing, disiapkan, completed, selesai)
        return null;
    }
  }

  String? _extractPaymentStatusFromMap(Map<String, dynamic> data) {
    if (data['is_paid'] == true) return 'settlement';
    final candidates = [
      _normalizePaymentStatus(data['payment_status']),
      _normalizePaymentStatus(data['midtrans_status']),
      _normalizePaymentStatus(data['transaction_status']),
    ].whereType<String>().toList();

    if (candidates.contains('settlement')) return 'settlement';
    if (candidates.contains('expire')) return 'expire';
    if (candidates.contains('cancel')) return 'cancel';
    if (candidates.contains('pending')) return 'pending';
    return null;
  }

  bool _isPendingStatus(String? status) {
    final normalized = _normalizePaymentStatus(status);
    return normalized == 'pending';
  }

  Future<void> _fetchOrderDetailWithRetry() async {
    final code = _cleanOrderCode;
    if (code.isEmpty || code == 'ORD-9042') return;

    await _fetchOrderDetail(code);
    if (!mounted || !_isPendingStatus(_paymentStatus)) return;

    _syncTimer?.cancel();
    _pollAttempts = 0;
    _syncTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
      if (!mounted || !_isPendingStatus(_paymentStatus) || _pollAttempts >= 15) {
        timer.cancel();
        return;
      }
      _pollAttempts++;
      await _fetchOrderDetail(code);
    });
  }

  static const List<String> _bulanSingkat = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MEI',
    'JUN',
    'JUL',
    'AGU',
    'SEP',
    'OKT',
    'NOV',
    'DES',
  ];

  String? _formatTransactionTime(dynamic raw) {
    if (raw == null) return null;
    final text = raw.toString().trim();
    if (text.isEmpty ||
        text.toLowerCase() == 'null' ||
        text.toLowerCase() == 'baru saja') {
      return null;
    }

    final parsed = DateTime.tryParse(text);
    if (parsed != null) {
      final local = parsed.toLocal();
      final dd = local.day.toString().padLeft(2, '0');
      final mmm = _bulanSingkat[local.month - 1];
      final yyyy = local.year.toString();
      final hh = local.hour.toString().padLeft(2, '0');
      final mm = local.minute.toString().padLeft(2, '0');
      return '$dd $mmm $yyyy • $hh:$mm WIB';
    }

    return text;
  }

  String? _extractTransactionTimeFromMap(Map<String, dynamic> data) {
    const candidateKeys = [
      'created_at',
      'transaction_time',
      'paid_at',
      'updated_at',
    ];
    for (final key in candidateKeys) {
      final formatted = _formatTransactionTime(data[key]);
      if (formatted != null) return formatted;
    }
    return null;
  }

  Future<void> _fetchOrderDetail(String code) async {
    if (mounted) {
      setState(() => _isFetchingDetail = true);
    }
    try {
      final baseUri = Uri.parse(
        '${ApiConfig.kedaiOrdersUrl}/${Uri.encodeComponent(code)}',
      );
      final uri = baseUri.replace(
        queryParameters: {
          ...baseUri.queryParameters,
          '_ts': DateTime.now().millisecondsSinceEpoch.toString(),
        },
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 8));

      bool orderFoundFromKedaiApi = false;
      String? resolvedPaymentStatus;
      String? resolvedKitchenStatus;
      String? resolvedOrderCode;
      String? serverTransactionTime;
      String serverPaymentMethod = '';
      int? serverTotalPrice;
      String serverTable = '';
      List<CartItem>? parsedItems;

      if (response.statusCode == 200 && mounted) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final rawData = decoded['data'];
          final Map<String, dynamic> data = rawData is Map<String, dynamic>
              ? rawData
              : (rawData is Map ? Map<String, dynamic>.from(rawData) : decoded);

          orderFoundFromKedaiApi = true;
          resolvedPaymentStatus = _extractPaymentStatusFromMap(data);

          // Simpan status pesanan dapur secara terpisah agar tidak bercampur dengan status pembayaran
          final rawKitchen =
              (data['status'] ?? data['order_status'] ?? '').toString().trim();
          if (rawKitchen.isNotEmpty) {
            resolvedKitchenStatus = rawKitchen;
          }

          final serverCode =
              (data['order_code'] ?? data['id'] ?? '').toString().trim();
          if (serverCode.isNotEmpty) {
            resolvedOrderCode = serverCode;
          }

          serverPaymentMethod =
              (data['payment_method'] ?? '').toString().trim();
          serverTotalPrice =
              int.tryParse((data['total_price'] ?? '').toString());
          final serverOrderType =
              (data['order_type'] ?? '').toString().trim().toUpperCase();
          serverTable = (data['table_number'] ?? '').toString().trim();
          if (serverTable.isEmpty && serverOrderType == 'TAKE AWAY') {
            serverTable = 'Take Away';
          }
          serverTransactionTime = _extractTransactionTimeFromMap(data);
          final serverItems = data['items'];

          if (widget.cartItems.isEmpty &&
              serverItems is List &&
              serverItems.isNotEmpty) {
            parsedItems = serverItems.whereType<Map>().map((item) {
              final map = Map<String, dynamic>.from(item);
              return CartItem(
                name: (map['name'] ?? map['title'] ?? 'Pesanan').toString(),
                price: int.tryParse((map['price'] ?? 0).toString()) ?? 0,
                quantity: int.tryParse(
                        (map['qty'] ?? map['quantity'] ?? 1).toString()) ??
                    1,
              );
            }).toList();
          }
        }
      }

      // Fallback / verifikasi tambahan ke /api/payment/status/:orderCode jika masih pending atau belum tersinkron
      if (resolvedPaymentStatus == null ||
          _isPendingStatus(resolvedPaymentStatus)) {
        final lookupCode = (resolvedOrderCode != null &&
                resolvedOrderCode.isNotEmpty)
            ? resolvedOrderCode
            : code;
        final paymentStatusData =
            await PaymentService.checkPaymentStatus(lookupCode);
        if (paymentStatusData != null && mounted) {
          final gatewayPaymentStatus =
              _extractPaymentStatusFromMap(paymentStatusData);
          final hasKnownRecord = orderFoundFromKedaiApi ||
              paymentStatusData['is_paid'] == true ||
              paymentStatusData['is_expired'] == true ||
              paymentStatusData['payment_method'] != null ||
              paymentStatusData['payment_type'] != null ||
              paymentStatusData['gross_amount'] != null;

          if (gatewayPaymentStatus == 'settlement' ||
              gatewayPaymentStatus == 'expire' ||
              gatewayPaymentStatus == 'cancel') {
            resolvedPaymentStatus = gatewayPaymentStatus;
          } else if (gatewayPaymentStatus != null && hasKnownRecord) {
            resolvedPaymentStatus = gatewayPaymentStatus;
          }

          final pm =
              (paymentStatusData['payment_method'] ?? '').toString().trim();
          if (pm.isNotEmpty) {
            serverPaymentMethod = pm;
          }
          serverTransactionTime ??=
              _extractTransactionTimeFromMap(paymentStatusData);
        }
      }

      if (!mounted) return;
      setState(() {
        _isFetchingDetail = false;
        if (resolvedPaymentStatus != null) {
          _paymentStatus = resolvedPaymentStatus;
          if (!_isPendingStatus(resolvedPaymentStatus)) {
            _syncTimer?.cancel();
          }
        }
        if (resolvedKitchenStatus != null) {
          _kitchenStatus = resolvedKitchenStatus;
        }
        if (resolvedOrderCode != null &&
            resolvedOrderCode.isNotEmpty &&
            !_displayOrderNumber.toUpperCase().startsWith('RBR-')) {
          _displayOrderNumber = resolvedOrderCode;
        }
        if (serverPaymentMethod.isNotEmpty &&
            !(serverPaymentMethod.toLowerCase() == 'kasir' &&
                _paymentMethod.toLowerCase().contains('kasir'))) {
          _paymentMethod = serverPaymentMethod;
        }
        if (serverTotalPrice != null && serverTotalPrice > 0) {
          _totalPrice = serverTotalPrice;
        }
        if (serverTable.isNotEmpty &&
            (_tableName.isEmpty ||
                _tableName == '-' ||
                _tableName == 'Meja No. 04 (Dine-In)')) {
          _tableName = serverTable;
        }
        if (serverTransactionTime != null) {
          _transactionTime = serverTransactionTime;
        }
        if (parsedItems != null && parsedItems.isNotEmpty) {
          _cartItems = parsedItems;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _isFetchingDetail = false);
      }
      // Tetap gunakan data state saat ini bila request gagal
    }
  }

  bool get _isKedaiOrder =>
      _tableName.toLowerCase().contains('meja') ||
      _tableName.toLowerCase().contains('dine-in') ||
      _tableName.toLowerCase().contains('take away') ||
      _displayOrderNumber.startsWith('ORD-') ||
      _displayOrderNumber.startsWith('#ORD-') ||
      _displayOrderNumber.startsWith('RBR-KEDAI') ||
      _displayOrderNumber.startsWith('RBR-ORD') ||
      _cleanOrderCode.startsWith('RBR-KEDAI');

  int get _effectiveTotal {
    if (_totalPrice != null) return _totalPrice!;
    if (_cartItems.isNotEmpty) {
      return _cartItems.fold(0, (sum, item) => sum + item.totalPrice);
    }
    return 35000;
  }

  String _formatRupiah(int price) {
    return 'Rp ${price.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}';
  }

  @override
  Widget build(BuildContext context) {
    final effectiveItems = _cartItems.isNotEmpty
        ? _cartItems
        : const [
            CartItem(name: 'Kopi Susu Creamy', price: 18000, quantity: 1),
            CartItem(name: 'Americano Signature', price: 17000, quantity: 1),
          ];

    return Scaffold(
      backgroundColor: const Color(0xFF1E1C1A),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 430),
          decoration: BoxDecoration(
            color: AppColors.cream,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 25,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Scaffold(
            backgroundColor: AppColors.cream,
            appBar: AppBar(
              backgroundColor: AppColors.cream,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: AppColors.textMain),
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const MainScreen()),
                    (route) => false,
                  );
                },
              ),
              title: Text(
                _isKedaiOrder
                    ? 'Detail Pesanan / Resi'
                    : 'Detail Lokakarya / Resi',
                style: GoogleFonts.lora(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMain,
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.share_outlined, size: 20, color: AppColors.textMain),
                  onPressed: () {},
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: AppColors.maroon,
                    child: Text('RA', style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
            body: SafeArea(
              child: RefreshIndicator(
                color: AppColors.maroon,
                onRefresh: () async {
                  final code = _cleanOrderCode;
                  if (code.isNotEmpty && code != 'ORD-9042') {
                    await _fetchOrderDetail(code);
                  }
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Column(
                  children: [
                    const SizedBox(height: 10),
                    // Status Header
                    _buildHeaderStatus(),
                    const SizedBox(height: 20),

                    // Struk Container
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'KEDAI & GALERI RATNA',
                                style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textMuted),
                              ),
                              Text(
                                _displayOrderNumber,
                                style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.maroon),
                              ),
                            ],
                          ),
                          const Divider(color: AppColors.border, height: 20),
                          _buildDetailRow('Status Transaksi', _statusBadgeText()),
                          _buildDetailRow(
                            'Waktu Transaksi',
                            _transactionTime ??
                                (_isFetchingDetail ? 'Memuat...' : '-'),
                          ),
                          _buildDetailRow('Metode Pembayaran', _paymentMethod),
                          if (widget.vaNumber != null &&
                              widget.vaNumber!.isNotEmpty)
                            _buildDetailRow(
                                'Nomor Virtual Account', widget.vaNumber!),
                          if (widget.billerCode != null &&
                              widget.billerCode!.isNotEmpty &&
                              widget.billKey != null &&
                              widget.billKey!.isNotEmpty) ...[
                            _buildDetailRow(
                                'Kode Biller (Mandiri)', widget.billerCode!),
                            _buildDetailRow('Kode Tagihan', widget.billKey!),
                          ],
                          _buildDetailRow('Nomor Meja', _tableName),
                          const Divider(color: AppColors.border, height: 20),

                          Text('Rincian Pesanan', style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                          const SizedBox(height: 8),
                          ...effectiveItems.map(
                            (item) => _buildItemRow('${item.quantity}x ${item.name}', _formatRupiah(item.totalPrice)),
                          ),
                          const Divider(color: AppColors.border, height: 20),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Total Pembayaran', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                              Text(_formatRupiah(_effectiveTotal), style: GoogleFonts.lora(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // QR Code Resi
                          Center(
                            child: Column(
                              children: [
                                const Icon(Icons.qr_code_2, size: 70, color: AppColors.textMain),
                                Text(
                                  'Tunjukkan QR ini ke kasir jika diperlukan',
                                  style: GoogleFonts.plusJakartaSans(fontSize: 8, color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Tombol Kembali
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(builder: (context) => const MainScreen()),
                            (route) => false,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.maroon,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 2,
                        ),
                        child: Text(
                          'KEMBALI KE BERANDA',
                          style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1),
                        ),
                      ),
                    ),
                  ],
                ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _statusBadgeText() {
    // Gunakan status pembayaran (_paymentStatus), bukan status pesanan dapur (_kitchenStatus).
    final String? _ = _kitchenStatus;
    final status = (_paymentStatus ?? 'settlement').toLowerCase().trim();
    switch (status) {
      case 'settlement':
      case 'paid':
      case 'capture':
      case 'lunas':
        return 'LUNAS (SETTLEMENT)';
      case 'pending':
      case 'unpaid':
      case 'menunggu':
      case 'menunggu pembayaran':
        return 'MENUNGGU';
      case 'expire':
      case 'expired':
        return 'KEDALUWARSA';
      case 'cancel':
      case 'cancelled':
      case 'deny':
      case 'failed':
        return 'DIBATALKAN';
      default:
        return status.toUpperCase();
    }
  }

  Widget _buildHeaderStatus() {
    // Badge atas wajib membaca kolom status pembayaran (_paymentStatus).
    final status = (_paymentStatus ?? 'settlement').toLowerCase().trim();
    final bool isExpired = status == 'expire' || status == 'expired';
    final bool isCancelled = status == 'cancel' ||
        status == 'cancelled' ||
        status == 'deny' ||
        status == 'failed';
    final bool isPending = status == 'pending' ||
        status == 'unpaid' ||
        status == 'menunggu' ||
        status == 'menunggu pembayaran';

    final Color circleColor = (isExpired || isCancelled)
        ? const Color(0xFFDC2626)
        : (isPending ? const Color(0xFFD97706) : AppColors.maroon);

    final IconData icon = (isExpired || isCancelled)
        ? Icons.close_rounded
        : (isPending ? Icons.access_time_rounded : Icons.check);

    final String badgeText = isExpired
        ? 'TRANSAKSI KEDALUWARSA'
        : isCancelled
            ? 'TRANSAKSI DIBATALKAN'
            : (isPending ? 'MENUNGGU PEMBAYARAN' : 'TRANSAKSI TERVERIFIKASI');

    final String titleText = isExpired
        ? 'Pembayaran Kedaluwarsa'
        : isCancelled
            ? 'Pembayaran Dibatalkan'
            : (isPending ? 'Menunggu Pembayaran' : 'Pembayaran Berhasil');

    final String descText = isExpired
        ? 'Waktu pembayaran transaksi telah berakhir. Silakan lakukan pemesanan ulang.'
        : isCancelled
            ? 'Transaksi pembayaran dibatalkan. Silakan lakukan pemesanan ulang.'
            : (isPending
                ? 'Pesanan telah diterima. Silakan selesaikan pembayaran ke kasir atau transfer VA.'
                : 'E-tiket / resi telah terbit dan dikirimkan secara otomatis ke email Anda.');

    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: circleColor,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 32),
        ),
        const SizedBox(height: 12),
        Text(
          badgeText,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 9,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          titleText,
          style: GoogleFonts.lora(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.textMain,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          descText,
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
              fontSize: 10, color: AppColors.textMuted),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppColors.textMuted)),
          ),
          const SizedBox(width: 8),
          Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.textMain)),
        ],
      ),
    );
  }

  Widget _buildItemRow(String name, String price) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(name, style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppColors.textMain)),
          ),
          const SizedBox(width: 8),
          Text(price, style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.textMain)),
        ],
      ),
    );
  }
}