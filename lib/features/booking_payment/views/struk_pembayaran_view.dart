import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/features/kedai_kopi/models/cart_item_model.dart';
import 'package:mobile_app/core/theme/colors.dart';
import 'package:mobile_app/features/home/views/main_screen.dart';

class StrukPembayaranView extends StatelessWidget {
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

  bool get _isKedaiOrder =>
      tableName.toLowerCase().contains('meja') ||
      tableName.toLowerCase().contains('dine-in') ||
      orderNumber.startsWith('ORD-') ||
      orderNumber.startsWith('#ORD-') ||
      orderNumber.startsWith('RBR-KEDAI');

  int get _effectiveTotal {
    if (totalPrice != null) return totalPrice!;
    if (cartItems.isNotEmpty) {
      return cartItems.fold(0, (sum, item) => sum + item.totalPrice);
    }
    return 35000;
  }

  String _formatRupiah(int price) {
    return 'Rp ${price.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}';
  }

  @override
  Widget build(BuildContext context) {
    final effectiveItems = cartItems.isNotEmpty
        ? cartItems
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
                                orderNumber,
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
                              transactionTime ?? '28 SEP 2026 • 18:30 WIB'),
                          _buildDetailRow('Metode Pembayaran', paymentMethod),
                          if (vaNumber != null && vaNumber!.isNotEmpty)
                            _buildDetailRow('Nomor Virtual Account', vaNumber!),
                          if (billerCode != null &&
                              billerCode!.isNotEmpty &&
                              billKey != null &&
                              billKey!.isNotEmpty) ...[
                            _buildDetailRow('Kode Biller (Mandiri)', billerCode!),
                            _buildDetailRow('Kode Tagihan', billKey!),
                          ],
                          _buildDetailRow('Nomor Meja', tableName),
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
    final status = (transactionStatus ?? 'settlement').toLowerCase().trim();
    switch (status) {
      case 'settlement':
      case 'paid':
      case 'selesai':
        return 'LUNAS (SETTLEMENT)';
      case 'pending':
        return 'MENUNGGU PEMBAYARAN';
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
    final status = (transactionStatus ?? 'settlement').toLowerCase().trim();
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