import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_app/core/config/api_config.dart';
import 'package:mobile_app/features/kedai_kopi/models/cart_item_model.dart';
import 'package:mobile_app/core/theme/colors.dart';
import 'package:mobile_app/features/home/views/main_screen.dart';

class StrukPembayaranView extends StatefulWidget {
  final List<CartItem> cartItems;
  final int? totalPrice;
  final int? subtotal;
  final String orderNumber;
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

class _StrukPembayaranViewState extends State<StrukPembayaranView> {
  late List<CartItem> _cartItems;
  int? _totalPrice;
  late String _paymentMethod;
  late String _tableName;
  String? _transactionTime;
  String? _transactionStatus;

  @override
  void initState() {
    super.initState();
    _cartItems = widget.cartItems;
    _totalPrice = widget.totalPrice;
    _paymentMethod = widget.paymentMethod;
    _tableName = widget.tableName;
    _transactionTime = widget.transactionTime;
    _transactionStatus = widget.transactionStatus;
    _fetchOrderDetailWithRetry();
  }

  String get _cleanOrderCode {
    final raw = widget.orderNumber.trim();
    return raw.startsWith('#') ? raw.substring(1).trim() : raw;
  }

  bool _isPendingStatus(String? status) {
    final normalized = (status ?? '').trim().toLowerCase();
    return normalized == 'pending' ||
        normalized == 'unpaid' ||
        normalized == 'menunggu';
  }

  Future<void> _fetchOrderDetailWithRetry() async {
    final code = _cleanOrderCode;
    if (code.isEmpty || code == 'ORD-9042') return;

    await _fetchOrderDetail(code);

    for (int attempt = 0; attempt < 2; attempt++) {
      if (!mounted || !_isPendingStatus(_transactionStatus)) return;
      await Future<void>.delayed(const Duration(seconds: 2));
      if (!mounted) return;
      await _fetchOrderDetail(code);
    }
  }

  Future<void> _fetchOrderDetail(String code) async {
    try {
      final uri = Uri.parse(
        '${ApiConfig.kedaiOrdersUrl}/${Uri.encodeComponent(code)}',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200 || !mounted) return;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return;

      final rawData = decoded['data'];
      final Map<String, dynamic> data = rawData is Map<String, dynamic>
          ? rawData
          : (rawData is Map ? Map<String, dynamic>.from(rawData) : decoded);

      final rawPayStatus =
          (data['transaction_status'] ?? data['payment_status'] ?? '')
              .toString()
              .trim()
              .toLowerCase();

      String? resolvedStatus;
      if (rawPayStatus == 'unpaid') {
        resolvedStatus = 'pending';
      } else if (rawPayStatus.isNotEmpty) {
        resolvedStatus = rawPayStatus;
      }

      final serverPaymentMethod =
          (data['payment_method'] ?? '').toString().trim();
      final serverTotalPrice =
          int.tryParse((data['total_price'] ?? '').toString());
      final serverTable = (data['table_number'] ?? '').toString().trim();
      final serverItems = data['items'];

      List<CartItem>? parsedItems;
      if (widget.cartItems.isEmpty &&
          serverItems is List &&
          serverItems.isNotEmpty) {
        parsedItems = serverItems.whereType<Map>().map((item) {
          final map = Map<String, dynamic>.from(item);
          return CartItem(
            name: (map['name'] ?? map['title'] ?? 'Pesanan').toString(),
            price: int.tryParse((map['price'] ?? 0).toString()) ?? 0,
            quantity:
                int.tryParse((map['qty'] ?? map['quantity'] ?? 1).toString()) ??
                    1,
          );
        }).toList();
      }

      if (!mounted) return;
      setState(() {
        if (resolvedStatus != null) {
          _transactionStatus = resolvedStatus;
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
        if (parsedItems != null && parsedItems.isNotEmpty) {
          _cartItems = parsedItems;
        }
      });
    } catch (_) {
      // Tetap gunakan data state saat ini bila request gagal
    }
  }

  bool get _isKedaiOrder =>
      _tableName.toLowerCase().contains('meja') ||
      _tableName.toLowerCase().contains('dine-in') ||
      widget.orderNumber.startsWith('ORD-') ||
      widget.orderNumber.startsWith('#ORD-') ||
      widget.orderNumber.startsWith('RBR-KEDAI');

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
              child: SingleChildScrollView(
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
                                widget.orderNumber,
                                style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.maroon),
                              ),
                            ],
                          ),
                          const Divider(color: AppColors.border, height: 20),
                          _buildDetailRow('Status Transaksi', _statusBadgeText()),
                          _buildDetailRow('Waktu Transaksi',
                              _transactionTime ?? '28 SEP 2026 • 18:30 WIB'),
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
    );
  }

  String _statusBadgeText() {
    final status = (_transactionStatus ?? 'settlement').toLowerCase().trim();
    switch (status) {
      case 'settlement':
      case 'paid':
      case 'capture':
      case 'lunas':
      case 'selesai':
        return 'LUNAS (SETTLEMENT)';
      case 'pending':
        return 'MENUNGGU';
      case 'expire':
      case 'expired':
        return 'KEDALUWARSA';
      case 'cancel':
      case 'deny':
        return 'DIBATALKAN';
      default:
        return status.toUpperCase();
    }
  }

  Widget _buildHeaderStatus() {
    final status = (_transactionStatus ?? 'settlement').toLowerCase().trim();
    final bool isExpired = status == 'expire' || status == 'expired';
    final bool isPending = status == 'pending';

    final Color circleColor = isExpired
        ? const Color(0xFFDC2626)
        : (isPending ? const Color(0xFFD97706) : AppColors.maroon);

    final IconData icon = isExpired
        ? Icons.close_rounded
        : (isPending ? Icons.access_time_rounded : Icons.check);

    final String badgeText = isExpired
        ? 'TRANSAKSI KEDALUWARSA'
        : (isPending ? 'MENUNGGU PEMBAYARAN' : 'TRANSAKSI TERVERIFIKASI');

    final String titleText = isExpired
        ? 'Pembayaran Kedaluwarsa'
        : (isPending ? 'Menunggu Pembayaran' : 'Pembayaran Berhasil');

    final String descText = isExpired
        ? 'Waktu pembayaran transaksi telah berakhir. Silakan lakukan pemesanan ulang.'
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