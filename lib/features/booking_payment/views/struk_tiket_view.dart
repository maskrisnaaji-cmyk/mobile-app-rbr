import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_app/core/config/api_config.dart';
import 'package:mobile_app/core/services/payment_service.dart';
import 'package:mobile_app/core/services/user_session.dart';
import 'package:mobile_app/core/theme/colors.dart';
import 'package:mobile_app/core/widgets/mobile_frame.dart';
import 'package:mobile_app/features/home/views/main_screen.dart';

class StrukTiketView extends StatefulWidget {
  final String bookingId;
  final String? orderId;
  final String eventTitle;
  final String category;
  final String eventTime;
  final String eventLocation;
  final String buyerName;
  final String buyerEmail;
  final String buyerPhone;
  final String ticketType;
  final int ticketCount;
  final String totalPrice;
  final String paymentMethod;
  final String? vaNumber;
  final String? billerCode;
  final String? billKey;
  final String? transactionStatus;

  const StrukTiketView({
    super.key,
    this.bookingId = '',
    this.orderId,
    this.eventTitle = '',
    this.category = '',
    this.eventTime = '',
    this.eventLocation = '',
    this.buyerName = '',
    this.buyerEmail = '',
    this.buyerPhone = '',
    this.ticketType = '',
    this.ticketCount = 1,
    this.totalPrice = '',
    this.paymentMethod = '',
    this.vaNumber,
    this.billerCode,
    this.billKey,
    this.transactionStatus,
  });

  @override
  State<StrukTiketView> createState() => _StrukTiketViewState();
}

class _StrukTiketViewState extends State<StrukTiketView> {
  String? _transactionStatus;
  late String _paymentMethod;
  late String _buyerName;
  late String _buyerEmail;
  late String _buyerPhone;
  late String _ticketType;
  late int _ticketCount;
  late String _bookingId;
  late String _eventTitle;
  late String _category;
  late String _eventTime;
  late String _eventLocation;
  late String _totalPrice;

  @override
  void initState() {
    super.initState();
    _transactionStatus = widget.transactionStatus;
    _paymentMethod = widget.paymentMethod;
    _buyerName = widget.buyerName.trim();
    _buyerEmail = widget.buyerEmail.trim();
    _buyerPhone = widget.buyerPhone.trim();
    _ticketType = widget.ticketType.trim();
    _ticketCount = widget.ticketCount > 0 ? widget.ticketCount : 1;
    _bookingId = widget.bookingId.trim();
    _eventTitle = widget.eventTitle.trim();
    _category = widget.category.trim();
    _eventTime = widget.eventTime.trim();
    _eventLocation = widget.eventLocation.trim();
    _totalPrice = _formatRupiahDisplay(widget.totalPrice);
    _fetchTicketStatusWithRetry();
  }

  String _formatRupiahDisplay(dynamic raw) {
    final text = (raw ?? '').toString().trim();
    if (text.isEmpty) return 'Rp 0';
    // Ambil nilai numerik bila string berupa angka mentah atau format Rp tanpa titik
    final numericParsed = num.tryParse(text);
    if (numericParsed != null) {
      final intVal = numericParsed.round();
      final formatted = intVal.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.');
      return 'Rp $formatted';
    }
    final digitsOnly = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isNotEmpty) {
      final intVal = int.tryParse(digitsOnly) ?? 0;
      final formatted = intVal.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.');
      return 'Rp $formatted';
    }
    return text;
  }

  String _formatPaymentMethod(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return '-';
    final normalized = trimmed.toLowerCase();

    if (normalized == 'snap') {
      return 'Virtual Account / Midtrans';
    }
    if (normalized == 'bank_transfer') {
      return 'Virtual Account';
    }
    if (normalized == 'bca_va' ||
        normalized == 'va_bca' ||
        normalized == 'va bca') {
      return 'VA BCA';
    }
    if (normalized == 'bri_va' ||
        normalized == 'va_bri' ||
        normalized == 'va bri') {
      return 'VA BRI';
    }
    if (normalized == 'bni_va' ||
        normalized == 'va_bni' ||
        normalized == 'va bni') {
      return 'VA BNI';
    }
    if (normalized == 'mandiri_va' ||
        normalized == 'va_mandiri' ||
        normalized == 'va mandiri' ||
        normalized == 'echannel') {
      return 'VA Mandiri';
    }
    if (normalized == 'permata_va' ||
        normalized == 'va_permata' ||
        normalized == 'va permata') {
      return 'VA Permata';
    }
    if (normalized == 'qris') {
      return 'QRIS';
    }
    if (normalized == 'gopay') {
      return 'GoPay';
    }
    if (normalized == 'shopeepay') {
      return 'ShopeePay';
    }
    return trimmed;
  }

  bool _isPendingStatus(String? status) {
    final normalized = (status ?? '').trim().toLowerCase();
    return normalized == 'pending' ||
        normalized == 'unpaid' ||
        normalized == 'menunggu' ||
        normalized == 'menunggu pembayaran';
  }

  String get _cleanOrderCode {
    final explicit = (widget.orderId ?? '').trim();
    if (explicit.isNotEmpty) {
      return explicit.startsWith('#') ? explicit.substring(1).trim() : explicit;
    }
    final raw = widget.bookingId.trim();
    return raw.startsWith('#') ? raw.substring(1).trim() : raw;
  }

  Future<void> _fetchTicketStatusWithRetry() async {
    final code = _cleanOrderCode;
    if (code.isEmpty) return;

    await _fetchTicketStatus(code);

    for (int attempt = 0; attempt < 2; attempt++) {
      if (!mounted || !_isPendingStatus(_transactionStatus)) return;
      await Future<void>.delayed(const Duration(seconds: 2));
      if (!mounted) return;
      await _fetchTicketStatus(code);
    }
  }

  Future<void> _fetchTicketStatus(String code) async {
    try {
      // 0. Ambil detail tiket aktual (pemesan, tier, quantity, status) dari GET /api/events/tickets/:orderId
      try {
        final detailUri = Uri.parse(
          '${ApiConfig.eventsUrl}/tickets/${Uri.encodeComponent(code)}',
        ).replace(queryParameters: {
          '_ts': DateTime.now().millisecondsSinceEpoch.toString(),
        });
        final detailRes =
            await http.get(detailUri).timeout(const Duration(seconds: 8));
        if (detailRes.statusCode == 200 && mounted) {
          final decoded = jsonDecode(detailRes.body);
          if (decoded is Map<String, dynamic> && decoded['data'] is Map) {
            final d = Map<String, dynamic>.from(decoded['data'] as Map);
            final rawSt = (d['status'] ?? '').toString().trim().toLowerCase();
            final pm = (d['payment_method'] ?? '').toString().trim();
            final bName = (d['nama_pemesan'] ?? d['customer_name'] ?? '')
                .toString()
                .trim();
            final bEmail = (d['email_pemesan'] ?? d['customer_email'] ?? '')
                .toString()
                .trim();
            final bPhone = (d['no_whatsapp'] ?? d['customer_phone'] ?? '')
                .toString()
                .trim();
            final tType = (d['jenis_tiket'] ?? d['tier_name'] ?? '')
                .toString()
                .trim();
            final tQty = int.tryParse((d['quantity'] ?? '').toString());
            final rawAmount = d['amount'] ?? d['total'] ?? d['gross_amount'];
            final evTitle = (d['event_title'] ?? '').toString().trim();
            final evCat = (d['event_category'] ?? '').toString().trim();
            final evTime = (d['schedule'] ?? d['event_time'] ?? '').toString().trim();
            final evLoc = (d['event_location'] ?? '').toString().trim();
            final srvCode = (d['order_id'] ?? d['ticket_code'] ?? '').toString().trim();

            setState(() {
              if (rawSt == 'lunas' ||
                  rawSt == 'paid' ||
                  rawSt == 'settlement' ||
                  rawSt == 'capture') {
                _transactionStatus = 'settlement';
              } else if (rawSt.isNotEmpty) {
                _transactionStatus = rawSt;
              }
              if (pm.isNotEmpty &&
                  pm.toLowerCase() != 'midtrans' &&
                  pm.toLowerCase() != 'snap') {
                _paymentMethod = pm;
              }
              if (bName.isNotEmpty) _buyerName = bName;
              if (bEmail.isNotEmpty) _buyerEmail = bEmail;
              if (bPhone.isNotEmpty) _buyerPhone = bPhone;
              if (tType.isNotEmpty) _ticketType = tType;
              if (tQty != null && tQty > 0) _ticketCount = tQty;
              if (rawAmount != null && rawAmount.toString().trim().isNotEmpty) {
                _totalPrice = _formatRupiahDisplay(rawAmount);
              }
              if (_eventTitle.isEmpty && evTitle.isNotEmpty) _eventTitle = evTitle;
              if (_category.isEmpty && evCat.isNotEmpty) _category = evCat;
              if (_eventTime.isEmpty && evTime.isNotEmpty) _eventTime = evTime;
              if (_eventLocation.isEmpty && evLoc.isNotEmpty) _eventLocation = evLoc;
              if (_bookingId.isEmpty && srvCode.isNotEmpty) _bookingId = srvCode;
            });
          }
        }
      } catch (_) {}

      // 1. Jika kode terlihat seperti order_id Midtrans (atau bukan TKT-XXXX display code), cek /api/payment/status/:orderId
      final isDisplayTicketCode = RegExp(r'^TKT-\d+$', caseSensitive: false).hasMatch(code);
      if (!isDisplayTicketCode) {
        final statusData = await PaymentService.checkPaymentStatus(code);
        if (statusData != null && mounted) {
          final txStatus = (statusData['transaction_status'] ?? '')
              .toString()
              .trim()
              .toLowerCase();
          final isPaid = statusData['is_paid'] == true;
          final pm = (statusData['payment_method'] ?? '').toString().trim();
          final bName = (statusData['nama_pemesan'] ?? statusData['customer_name'] ?? '')
              .toString()
              .trim();
          final bEmail = (statusData['email_pemesan'] ?? statusData['customer_email'] ?? '')
              .toString()
              .trim();
          final bPhone = (statusData['no_whatsapp'] ?? statusData['customer_phone'] ?? '')
              .toString()
              .trim();
          final tType = (statusData['jenis_tiket'] ?? statusData['tier_name'] ?? '')
              .toString()
              .trim();
          final tQty = int.tryParse((statusData['quantity'] ?? '').toString());

          setState(() {
            if (isPaid) {
              _transactionStatus = 'settlement';
            } else if (txStatus.isNotEmpty) {
              _transactionStatus = txStatus;
            }
            if (pm.isNotEmpty &&
                pm.toLowerCase() != 'midtrans' &&
                pm.toLowerCase() != 'snap') {
              _paymentMethod = pm;
            }
            if (bName.isNotEmpty) _buyerName = bName;
            if (bEmail.isNotEmpty) _buyerEmail = bEmail;
            if (bPhone.isNotEmpty) _buyerPhone = bPhone;
            if (tType.isNotEmpty) _ticketType = tType;
            if (tQty != null && tQty > 0) _ticketCount = tQty;
          });
          if (isPaid) return;
        }
      }

      // 2. Fallback sinkronisasi via /api/users/realtime-profile (jika dibuka dari riwayat dengan #TKT-...)
      final session = UserSession.instance;
      if (!session.isInitialized) {
        await session.init();
      }
      final email = session.email.trim().isNotEmpty
          ? session.email.trim()
          : _buyerEmail.trim();
      final userId = session.userId?.toString().trim() ?? '';

      final queryParams = <String, String>{};
      if (email.isNotEmpty) {
        queryParams['email'] = email;
      } else if (userId.isNotEmpty) {
        queryParams['userId'] = userId;
      }
      if (queryParams.isEmpty) return;

      final uri = Uri.parse('${ApiConfig.baseUrl}/users/realtime-profile')
          .replace(queryParameters: queryParams);
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200 || !mounted) return;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return;
      final tickets = decoded['tickets'];
      if (tickets is! List) return;

      final targetBooking = widget.bookingId.trim().toLowerCase();
      for (final raw in tickets) {
        if (raw is! Map) continue;
        final t = Map<String, dynamic>.from(raw);
        final tOrderId = (t['order_id'] ?? '').toString().trim();
        final tCode = (t['ticket_code'] ?? '').toString().trim().toLowerCase();
        if (tOrderId == code || (tCode.isNotEmpty && tCode == targetBooking)) {
          final rawStatus = (t['status'] ?? '').toString().trim().toLowerCase();
          final pm = (t['payment_method'] ?? '').toString().trim();
          final bName = (t['nama_pemesan'] ?? t['customer_name'] ?? '')
              .toString()
              .trim();
          final bEmail = (t['email_pemesan'] ?? t['customer_email'] ?? '')
              .toString()
              .trim();
          final bPhone = (t['no_whatsapp'] ?? t['customer_phone'] ?? '')
              .toString()
              .trim();
          final tType = (t['jenis_tiket'] ?? t['tier_name'] ?? '')
              .toString()
              .trim();
          final tQty = int.tryParse((t['quantity'] ?? '').toString());
          if (!mounted) return;
          setState(() {
            if (rawStatus == 'lunas' ||
                rawStatus == 'paid' ||
                rawStatus == 'settlement' ||
                rawStatus == 'capture') {
              _transactionStatus = 'settlement';
            } else if (rawStatus.isNotEmpty) {
              _transactionStatus = rawStatus;
            }
            if (pm.isNotEmpty &&
                pm.toLowerCase() != 'midtrans' &&
                pm.toLowerCase() != 'snap') {
              _paymentMethod = pm;
            }
            if (bName.isNotEmpty) _buyerName = bName;
            if (bEmail.isNotEmpty) _buyerEmail = bEmail;
            if (bPhone.isNotEmpty) _buyerPhone = bPhone;
            if (tType.isNotEmpty) _ticketType = tType;
            if (tQty != null && tQty > 0) _ticketCount = tQty;
          });
          break;
        }
      }
    } catch (_) {
      // Pertahankan state lokal jika gagal
    }
  }

  @override
  Widget build(BuildContext context) {
    return MobileFrame(
      child: Scaffold(
        backgroundColor: AppColors.bgCanvas,
        appBar: AppBar(
          backgroundColor: AppColors.bgCanvas,
          elevation: 0,
          leading: IconButton(
            icon:
                const Icon(Icons.arrow_back_rounded, color: AppColors.textMain),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const MainScreen()),
                (route) => false,
              );
            },
          ),
          title: Text(
            'E-Tiket Lokakarya',
            style: GoogleFonts.lora(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textMain,
            ),
          ),
          centerTitle: false,
          actions: [
            IconButton(
              icon: const Icon(Icons.share_outlined,
                  color: AppColors.textMain, size: 20),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Tautan E-Tiket berhasil disalin!'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: CircleAvatar(
                radius: 13,
                backgroundColor: AppColors.maroon,
                child: Text(
                  'RA',
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            children: [
              // 1. Success Indicator & Header
              _buildSuccessHeader(),
              const SizedBox(height: 18),

              // 2. Ticket Card with Cutout Design
              _buildTicketCard(),
              const SizedBox(height: 20),

              // 3. Action Buttons
              _buildActionButtons(context),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  bool get _isCash =>
      _paymentMethod.toLowerCase().contains('kasir') ||
      _paymentMethod.toLowerCase().contains('tunai') ||
      _paymentMethod.toLowerCase().contains('loket');

  bool get _isExpired {
    final status = (_transactionStatus ?? '').toLowerCase().trim();
    return status == 'expire' || status == 'expired';
  }

  bool get _isPending {
    final status = (_transactionStatus ?? '').toLowerCase().trim();
    return _isPendingStatus(status) || _isCash;
  }

  // --- Widget: Success Header Badge ---
  Widget _buildSuccessHeader() {
    final statusColor = _isExpired
        ? const Color(0xFFDC2626)
        : (_isPending ? const Color(0xFFD97706) : const Color(0xFF10B981));
    final statusBgColor = _isExpired
        ? const Color(0xFFDC2626).withValues(alpha: 0.12)
        : (_isPending
            ? const Color(0xFFD97706).withValues(alpha: 0.12)
            : const Color(0xFF10B981).withValues(alpha: 0.1));
    final textBadgeColor = _isExpired
        ? const Color(0xFFDC2626)
        : (_isPending ? const Color(0xFFB45309) : const Color(0xFF047857));

    final IconData headerIcon = _isExpired
        ? Icons.close_rounded
        : (_isCash
            ? Icons.storefront_rounded
            : (_isPending ? Icons.access_time_rounded : Icons.check_rounded));

    final String badgeText = _isExpired
        ? 'TRANSAKSI KEDALUWARSA'
        : (_isCash
            ? 'PESANAN TIKET DIBUAT (LOKET)'
            : (_isPending
                ? 'MENUNGGU PEMBAYARAN'
                : 'TRANSAKSI TERVERIFIKASI'));

    final String titleText = _isExpired
        ? 'Pembayaran Kedaluwarsa'
        : (_isPending ? 'Pesanan Tiket Dibuat' : 'Pembayaran Berhasil');

    final String descText = _isExpired
        ? 'Batas waktu pembayaran telah kedaluwarsa. Nomor VA / pesanan ini dinonaktifkan.'
        : (_isCash
            ? 'Silakan tunjukkan kode booking ini dan bayar tunai di loket tiket / meja kasir sebelum acara.'
            : (_isPending
                ? 'Pesanan tiket telah dibuat. Silakan selesaikan pembayaran ke nomor VA atau kasir.'
                : 'E-tiket resmi telah terbit dan dikirimkan otomatis ke email Anda.'));

    return Column(
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: statusColor,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: statusColor.withValues(alpha: 0.28),
                blurRadius: 16,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Icon(
            headerIcon,
            color: Colors.white,
            size: 34,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: statusBgColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            badgeText,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: textBadgeColor,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          titleText,
          style: GoogleFonts.lora(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.textMain,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          descText,
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }

  // --- Widget: Ticket Card ---
  Widget _buildTicketCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ticket Header Strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: AppColors.maroon,
              borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.confirmation_number_outlined,
                        color: Colors.white, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      'RUMAH BUDAYA RATNA',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _bookingId.isNotEmpty ? _bookingId : '-',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Main Event Details
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.tagBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _category.isNotEmpty ? _category : 'Agenda Budaya',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.maroon,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _eventTitle.isNotEmpty ? _eventTitle : '-',
                  style: GoogleFonts.lora(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 12),

                // Waktu & Tempat
                Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined,
                        size: 13, color: AppColors.maroon),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _eventTime.isNotEmpty ? _eventTime : '-',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMain,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 14, color: AppColors.maroon),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _eventLocation.isNotEmpty ? _eventLocation : '-',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Perforated Ticket Divider with Notches
          Row(
            children: [
              SizedBox(
                width: 12,
                height: 24,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.bgCanvas,
                    borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(12)),
                    border: Border.all(color: AppColors.border),
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final boxWidth = constraints.constrainWidth();
                    const dashWidth = 5.0;
                    const dashHeight = 1.0;
                    final dashCount = (boxWidth / (2 * dashWidth)).floor();
                    return Flex(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      direction: Axis.horizontal,
                      children: List.generate(dashCount, (_) {
                        return const SizedBox(
                          width: dashWidth,
                          height: dashHeight,
                          child: DecoratedBox(
                              decoration:
                                  BoxDecoration(color: AppColors.border)),
                        );
                      }),
                    );
                  },
                ),
              ),
              SizedBox(
                width: 12,
                height: 24,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.bgCanvas,
                    borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(12)),
                    border: Border.all(color: AppColors.border),
                  ),
                ),
              ),
            ],
          ),

          // Booker & Price Info
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                _buildInfoRow(
                    'Nama Pemesan', _buyerName.isNotEmpty ? _buyerName : '-'),
                _buildInfoRow(
                    'Email Aktif', _buyerEmail.isNotEmpty ? _buyerEmail : '-'),
                _buildInfoRow(
                    'No. WhatsApp', _buyerPhone.isNotEmpty ? _buyerPhone : '-'),
                _buildInfoRow(
                    'Jenis Tiket',
                    '${_ticketType.isNotEmpty ? _ticketType : '-'} ($_ticketCount Tiket)'),
                _buildInfoRow(
                    'Metode Pembayaran', _formatPaymentMethod(_paymentMethod)),
                if (widget.vaNumber != null && widget.vaNumber!.isNotEmpty)
                  _buildInfoRow('Nomor Virtual Account', widget.vaNumber!),
                if (widget.billerCode != null &&
                    widget.billerCode!.isNotEmpty &&
                    widget.billKey != null &&
                    widget.billKey!.isNotEmpty) ...[
                  _buildInfoRow('Kode Biller (Mandiri)', widget.billerCode!),
                  _buildInfoRow('Kode Tagihan', widget.billKey!),
                ],
                const Divider(color: AppColors.border, height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Pembayaran',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                        Text(
                          _totalPrice,
                          style: GoogleFonts.lora(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.maroon,
                          ),
                        ),
                      ],
                    ),
                    _buildPaymentStatusBadge(),
                  ],
                ),
                const SizedBox(height: 18),

                // QR Code Check-in
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.bgCanvas,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(
                          Icons.qr_code_2_rounded,
                          size: 96,
                          color: AppColors.textMain,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'KODE CHECK-IN: ${_cleanOrderCode.isNotEmpty ? _cleanOrderCode : (_bookingId.isNotEmpty ? _bookingId : '-')}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                          color: AppColors.textMain,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tunjukkan QR Code ini ke petugas resepsionis saat check-in di venue.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentStatusBadge() {
    final status = (_transactionStatus ?? '').toLowerCase().trim();
    final bool isExpired = status == 'expire' || status == 'expired';
    final bool isPending = _isPendingStatus(status) || _isCash;

    final Color bgColor = isExpired
        ? const Color(0xFFFEE2E2)
        : (isPending
            ? const Color(0xFFFEF3C7)
            : const Color(0xFF10B981).withValues(alpha: 0.12));

    final Color fgColor = isExpired
        ? const Color(0xFFDC2626)
        : (isPending ? const Color(0xFFB45309) : const Color(0xFF047857));

    final IconData icon = isExpired
        ? Icons.cancel_outlined
        : (isPending ? Icons.access_time_rounded : Icons.check_circle_rounded);

    final String label = isExpired
        ? 'KEDALUWARSA'
        : (_isCash
            ? 'BELUM LUNAS (LOKET)'
            : (isPending ? 'PENDING' : 'LUNAS (SETTLEMENT)'));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: fgColor, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textMain,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Widget: Action Buttons ---
  Widget _buildActionButtons(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Tombol Simpan E-Tiket / Struk
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'E-Tiket resmi berhasil disimpan ke galeri dokumen!',
                    style: GoogleFonts.plusJakartaSans(fontSize: 12),
                  ),
                  backgroundColor: AppColors.textMain,
                  duration: const Duration(seconds: 2),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            icon: const Icon(Icons.download_rounded,
                color: AppColors.maroon, size: 18),
            label: Text(
              'SIMPAN E-TIKET / STRUK',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.maroon,
                letterSpacing: 0.5,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.maroon, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              backgroundColor: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Tombol Kembali ke Beranda
        SizedBox(
          height: 50,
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
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
            ),
            child: Text(
              'KEMBALI KE BERANDA',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
