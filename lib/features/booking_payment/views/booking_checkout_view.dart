import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_app/core/services/user_session.dart';
import 'package:mobile_app/core/theme/colors.dart';
import 'package:mobile_app/core/widgets/mobile_frame.dart';
import 'package:mobile_app/features/agenda/models/presale_tier_model.dart';
import 'package:mobile_app/features/booking_payment/views/qris_payment_view.dart';
import 'package:mobile_app/features/booking_payment/views/va_payment_view.dart';
import 'package:mobile_app/features/booking_payment/views/struk_tiket_view.dart';
import 'package:mobile_app/features/booking_payment/widgets/payment_option_card.dart';
import 'package:mobile_app/features/booking_payment/viewmodels/booking_payment_viewmodel.dart';
import 'package:mobile_app/features/booking_payment/models/payment_model.dart';
import 'package:mobile_app/features/kedai_kopi/models/coupon_model.dart';

const Color _paymentTerracotta = Color(0xFF8B2B1B);

class BookingCheckoutView extends StatefulWidget {
  final String eventTitle;
  final String category;
  final String time;
  final String location;
  final String basePath;
  final String basePrice;
  final String? eventImage;
  final String? eventImageFallback;
  final int? eventId;
  final BookingCheckoutViewModel? viewModel;

  const BookingCheckoutView({
    super.key,
    this.eventTitle = 'Napak Tanah Jilid II Book Club & Pot Luck',
    this.category = 'Lokakarya Seni',
    this.time = '10 Sep • 15:30 WIB',
    this.location = 'Ruang Komunal Lt. 2, Rumah Budaya Ratna',
    this.basePath = '',
    this.basePrice = 'Rp 25.000',
    this.eventImage,
    this.eventImageFallback,
    this.eventId,
    this.viewModel,
  });

  @override
  State<BookingCheckoutView> createState() => _BookingCheckoutViewState();
}

class _BookingCheckoutViewState extends State<BookingCheckoutView> {
  final _formKey = GlobalKey<FormState>();
  late final BookingCheckoutViewModel _viewModel;

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;

  // --- Kupon Promo ---
  List<CultureCoupon> _coupons = [];
  CultureCoupon? _selectedCoupon;
  bool _isCurrentUserVerified = false;

  int get _discount =>
      _selectedCoupon?.discountFor(_viewModel.totalAmount) ?? 0;
  int get _finalTotal => _viewModel.totalAmount - _discount;

  @override
  void initState() {
    super.initState();
    _viewModel = widget.viewModel ?? BookingCheckoutViewModel();
    _nameController = TextEditingController(text: 'Budi Santoso');
    _emailController = TextEditingController(text: 'budi.santoso@gmail.com');
    _phoneController = TextEditingController(text: '0812-3456-7890');

    // Jika eventId ada, coba load presale tiers
    if (widget.eventId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _viewModel.loadPresaleTiers(widget.eventId!);
      });
    }
    _loadCoupons();
    _loadUserVerifiedStatus();
  }

  Future<void> _loadCoupons() async {
    try {
      final fetched = await CultureCoupon.fetchAll(orderType: 'agenda');
      if (mounted) setState(() => _coupons = fetched);
    } catch (_) {}
  }

  Future<void> _loadUserVerifiedStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString('user');
      if (userJson != null && mounted) {
        final userMap = jsonDecode(userJson) as Map<String, dynamic>;
        final isVerified = userMap['is_verified'] == 1 ||
            userMap['is_verified'] == true ||
            userMap['is_verified'] == '1';
        setState(() => _isCurrentUserVerified = isVerified);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return MobileFrame(
          child: Scaffold(
            backgroundColor: AppColors.bgCanvas,
            appBar: AppBar(
              backgroundColor: AppColors.bgCanvas,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded,
                    color: AppColors.textMain),
                onPressed: () => Navigator.pop(context),
              ),
              title: Text(
                'Booking Tiket / Checkout',
                style: GoogleFonts.lora(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMain,
                ),
              ),
              centerTitle: false,
              actions: [
                IconButton(
                  icon: const Icon(Icons.info_outline_rounded,
                      color: AppColors.textMain, size: 20),
                  onPressed: () {},
                ),
              ],
            ),
            body: SingleChildScrollView(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildEventInfoCard(),
                    const SizedBox(height: 16),
                    _buildTicketTypeSection(),
                    const SizedBox(height: 16),
                    _buildTicketQuantitySection(),
                    const SizedBox(height: 16),
                    _buildBookerFormSection(),
                    const SizedBox(height: 16),
                    _buildCouponSection(),
                    const SizedBox(height: 16),
                    _buildPaymentMethodSection(),
                    const SizedBox(height: 16),
                    _buildPriceSummaryCard(),
                    const SizedBox(height: 20),
                    _buildSubmitButton(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // --- Widget: Informasi Event ---
  Widget _buildEventInfoCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildEventBanner(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.tagBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        widget.category,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.maroon,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded,
                            color: Color(0xFFF59E0B), size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Pilihan Komunitas',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  widget.eventTitle,
                  style: GoogleFonts.lora(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded,
                        size: 13, color: AppColors.maroon),
                    const SizedBox(width: 6),
                    Text(
                      widget.time,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMain,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 14, color: AppColors.maroon),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        widget.location,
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
        ],
      ),
    );
  }

  Widget _buildEventBanner() {
    final image = widget.eventImage;
    if (image == null || image.isEmpty) return const SizedBox.shrink();

    Widget fallback() {
      final fb = widget.eventImageFallback;
      if (fb == null || fb.isEmpty) {
        return Container(color: _paymentTerracotta);
      }
      return Image.asset(fb,
          width: double.infinity,
          height: 170,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(color: _paymentTerracotta));
    }

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: image.startsWith('http')
          ? Image.network(image,
              width: double.infinity,
              height: 170,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => fallback())
          : Image.asset(image.startsWith('/') ? image.substring(1) : image,
              width: double.infinity,
              height: 170,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => fallback()),
    );
  }

  // --- Widget: Jenis Tiket Aktif (Otomatis Berurutan) ---
  Widget _buildTicketTypeSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.confirmation_number_outlined,
                      color: AppColors.maroon, size: 17),
                  const SizedBox(width: 8),
                  Text(
                    'JENIS TIKET AKTIF',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      color: AppColors.textMain,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _viewModel.isSoldOut
                      ? const Color(0xFFDC2626).withValues(alpha: 0.1)
                      : const Color(0xFF047857).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _viewModel.isSoldOut ? 'SOLD OUT' : 'TIKET AKTIF',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: _viewModel.isSoldOut
                        ? const Color(0xFFDC2626)
                        : const Color(0xFF047857),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_viewModel.isLoadingPresale)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: CircularProgressIndicator(color: AppColors.maroon),
              ),
            )
          else if (_viewModel.isSoldOut)
            _buildSoldOutCard()
          else if (_viewModel.isPresaleMode &&
              _viewModel.selectedPresaleTier != null)
            _buildActivePresaleTierCard(_viewModel.selectedPresaleTier!)
          else
            _buildStandardTicketCard(),
        ],
      ),
    );
  }

  Widget _buildSoldOutCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFDC2626).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.block_rounded,
              color: Color(0xFFDC2626),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Semua Tiket Telah Habis Terjual',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF991B1B),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Seluruh kuota tiket untuk agenda ini sudah habis (Sold Out).',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10.5,
                    color: const Color(0xFFB91C1C),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivePresaleTierCard(PresaleTierModel tier) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF7F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.maroon, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.maroon,
                      shape: BoxShape.circle,
                    ),
                    child:
                        const Icon(Icons.check, size: 12, color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Tiket ${tier.tierName}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMain,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF047857).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'TIKET AKTIF',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF047857),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${tier.formattedPrice} / orang',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.maroon,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        'Sisa ${tier.remainingQuota} tiket',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: tier.remainingQuota <= 5
                              ? const Color(0xFFDC2626)
                              : AppColors.textMain,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: tier.progressPercent,
                    minHeight: 5,
                    backgroundColor: AppColors.border,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(AppColors.maroon),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Penetapan tiket otomatis berurutan dari Presale 1 ke Presale 2 hingga Reguler sesuai ketersediaan kuota.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStandardTicketCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF7F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.maroon, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.maroon,
                      shape: BoxShape.circle,
                    ),
                    child:
                        const Icon(Icons.check, size: 12, color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Tiket Reguler',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMain,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF047857).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'TIKET AKTIF',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF047857),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_viewModel.formatRupiah(_viewModel.currentUnitPrice)} / orang',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.maroon,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Akses lokakarya dan sertifikat kehadiran digital.',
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
    );
  }

  // --- Widget: Jumlah Tiket ---
  Widget _buildTicketQuantitySection() {
    final isSoldOut = _viewModel.isSoldOut;
    final maxQty = _viewModel.maxAllowedQuantity;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'JUMLAH TIKET',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isSoldOut
                    ? 'Tiket telah habis terjual (0 tiket)'
                    : 'Maksimal $maxQty tiket (sesuai kuota aktif)',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  color:
                      isSoldOut ? const Color(0xFFDC2626) : AppColors.textMuted,
                  fontWeight: isSoldOut ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
          Container(
            decoration: BoxDecoration(
              color: AppColors.bgCanvas,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove,
                      size: 16, color: AppColors.maroon),
                  onPressed: (!isSoldOut && _viewModel.ticketQuantity > 1)
                      ? _viewModel.decrementQuantity
                      : null,
                  constraints:
                      const BoxConstraints(minWidth: 36, minHeight: 36),
                  padding: EdgeInsets.zero,
                ),
                Container(
                  constraints: const BoxConstraints(minWidth: 32),
                  alignment: Alignment.center,
                  child: Text(
                    '${_viewModel.ticketQuantity}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color:
                          isSoldOut ? AppColors.textMuted : AppColors.textMain,
                    ),
                  ),
                ),
                IconButton(
                  icon:
                      const Icon(Icons.add, size: 16, color: AppColors.maroon),
                  onPressed: (!isSoldOut && _viewModel.ticketQuantity < maxQty)
                      ? _viewModel.incrementQuantity
                      : null,
                  constraints:
                      const BoxConstraints(minWidth: 36, minHeight: 36),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Widget: Form Pemesan ---
  Widget _buildBookerFormSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.badge_outlined,
                  color: AppColors.maroon, size: 17),
              const SizedBox(width: 8),
              Text(
                'INFORMASI PEMESAN',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  color: AppColors.textMain,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'E-Tiket akan diterbitkan sesuai nama dan kontak di bawah ini.',
            style: GoogleFonts.plusJakartaSans(
                fontSize: 10, color: AppColors.textMuted),
          ),
          const SizedBox(height: 14),
          _buildFormField(
            controller: _nameController,
            label: 'Nama Lengkap',
            icon: Icons.person_outline_rounded,
            hint: 'Contoh: Budi Santoso',
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Nama wajib diisi' : null,
          ),
          const SizedBox(height: 12),
          _buildFormField(
            controller: _emailController,
            label: 'Email Aktif (Pengiriman E-Tiket)',
            icon: Icons.mail_outline_rounded,
            hint: 'Contoh: budi@gmail.com',
            keyboardType: TextInputType.emailAddress,
            validator: (v) =>
                v == null || !v.contains('@') ? 'Email tidak valid' : null,
          ),
          const SizedBox(height: 12),
          _buildFormField(
            controller: _phoneController,
            label: 'No. WhatsApp (Notifikasi Booking)',
            icon: Icons.phone_android_rounded,
            hint: 'Contoh: 081234567890',
            keyboardType: TextInputType.phone,
            validator: (v) => v == null || v.trim().length < 8
                ? 'Nomor HP tidak valid'
                : null,
          ),
        ],
      ),
    );
  }

  // --- Widget: Kupon & Promo ---
  Widget _buildCouponSection() {
    final coupon = _selectedCoupon;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.confirmation_number_outlined,
                  color: AppColors.maroon, size: 17),
              const SizedBox(width: 8),
              Text(
                'KUPON & PROMO',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  color: AppColors.textMain,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: _showCouponPickerSheet,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.bgCanvas,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: coupon != null ? AppColors.maroon : AppColors.border,
                  width: coupon != null ? 1.5 : 1.0,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    coupon != null
                        ? Icons.check_circle_outline_rounded
                        : Icons.local_offer_outlined,
                    color:
                        coupon != null ? AppColors.maroon : AppColors.textMuted,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: coupon != null
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                coupon.code,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.maroon,
                                ),
                              ),
                              Text(
                                coupon.description,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            _coupons.isEmpty
                                ? 'Memuat kupon...'
                                : 'Pilih kupon promo',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textMuted,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          if (coupon != null) ...[
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () => setState(() => _selectedCoupon = null),
              child: Center(
                child: Text(
                  'Batalkan pilihan kupon',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.maroon,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showCouponPickerSheet() async {
    final selected = await showModalBottomSheet<CultureCoupon>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.65,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0E0E0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Pilih Kupon Budaya',
                  style: GoogleFonts.lora(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMain,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: _coupons.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('Belum ada kupon tersedia.'),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 4),
                        itemCount: _coupons.length,
                        itemBuilder: (_, index) {
                          final coupon = _coupons[index];
                          final isDisabled = coupon.isVerifiedOnly &&
                              !(_isCurrentUserVerified ||
                                  UserSession.instance.isVerified);
                          final isSelected =
                              _selectedCoupon?.code == coupon.code;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Opacity(
                              opacity: isDisabled ? 0.5 : 1.0,
                              child: InkWell(
                                onTap: isDisabled
                                    ? null
                                    : () => Navigator.pop(ctx, coupon),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColors.maroon
                                          : AppColors.border,
                                      width: isSelected ? 1.5 : 1.0,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(9),
                                        decoration: BoxDecoration(
                                          color: isDisabled
                                              ? const Color(0xFFF5F5F5)
                                              : AppColors.tagBg,
                                          borderRadius:
                                              BorderRadius.circular(9),
                                        ),
                                        child: Icon(
                                          isDisabled
                                              ? Icons.lock_outline_rounded
                                              : Icons
                                                  .confirmation_number_outlined,
                                          color: isDisabled
                                              ? AppColors.greyText
                                              : AppColors.maroon,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Text(
                                                  coupon.code,
                                                  style: GoogleFonts
                                                      .plusJakartaSans(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: isDisabled
                                                        ? AppColors.greyText
                                                        : AppColors.textMain,
                                                  ),
                                                ),
                                                if (coupon.discountLabel
                                                    .isNotEmpty) ...[
                                                  const SizedBox(width: 6),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: AppColors.maroon
                                                          .withValues(
                                                              alpha: 0.08),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              5),
                                                    ),
                                                    child: Text(
                                                      coupon.discountLabel,
                                                      style: GoogleFonts
                                                          .plusJakartaSans(
                                                        fontSize: 9,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: AppColors.maroon,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              coupon.description,
                                              style:
                                                  GoogleFonts.plusJakartaSans(
                                                fontSize: 10,
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                            if (coupon.isVerifiedOnly) ...[
                                              const SizedBox(height: 4),
                                              Row(
                                                children: [
                                                  Icon(
                                                    Icons
                                                        .verified_user_outlined,
                                                    size: 11,
                                                    color: isDisabled
                                                        ? AppColors.greyText
                                                        : const Color(
                                                            0xFF047857),
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Text(
                                                    'Khusus Member Terverifikasi',
                                                    style: GoogleFonts
                                                        .plusJakartaSans(
                                                      fontSize: 9,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: isDisabled
                                                          ? AppColors.greyText
                                                          : const Color(
                                                              0xFF047857),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        isDisabled
                                            ? Icons.block_rounded
                                            : Icons.chevron_right_rounded,
                                        color: AppColors.textMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              if (_selectedCoupon != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 12),
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx, null);
                      setState(() => _selectedCoupon = null);
                    },
                    child: Center(
                      child: Text(
                        'Batalkan pilihan kupon',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.maroon,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (selected != null) setState(() => _selectedCoupon = selected);
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textMain,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textMain,
          ),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 16, color: AppColors.maroon),
            hintText: hint,
            hintStyle: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: AppColors.textMuted.withValues(alpha: 0.6),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            filled: true,
            fillColor: AppColors.bgCanvas,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.maroon, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  // --- Widget: Metode Pembayaran (Disamakan Total dengan Modul Kedai Kopi) ---
  Widget _buildPaymentMethodSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.payment_rounded,
                      color: AppColors.maroon, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Metode Pembayaran',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkText,
                    ),
                  ),
                ],
              ),
              Text(
                'Pilih Salah Satu',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  color: AppColors.greyText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          PaymentOptionCard(
            title: 'QRIS Nasional',
            badge: 'INSTAN',
            subtitle: 'BCA, GoPay, OVO, ShopeePay, Dana, LinkAja',
            isSelected:
                _viewModel.selectedPaymentMethod == CheckoutPaymentMethod.qris,
            onTap: () =>
                _viewModel.selectPaymentMethod(CheckoutPaymentMethod.qris),
          ),
          const SizedBox(height: 8),
          PaymentOptionCard(
            title: 'Bayar di Kasir (Tunai)',
            badge: 'Loket Tiket',
            subtitle:
                'Bayar langsung di loket tiket / meja kasir setelah memesan',
            isSelected:
                _viewModel.selectedPaymentMethod == CheckoutPaymentMethod.cash,
            onTap: () =>
                _viewModel.selectPaymentMethod(CheckoutPaymentMethod.cash),
          ),
          const SizedBox(height: 8),
          PaymentOptionCard(
            title: 'Transfer Bank (Virtual Account)',
            badge: 'VA 24 JAM',
            subtitle: 'BCA, BNI, BRI, Mandiri, Permata, CIMB',
            isSelected: _viewModel.selectedPaymentMethod ==
                CheckoutPaymentMethod.bankTransfer,
            onTap: () => _viewModel
                .selectPaymentMethod(CheckoutPaymentMethod.bankTransfer),
          ),
          // ── Sub-panel pemilih bank VA ─────────────────────────────────
          if (_viewModel.selectedPaymentMethod ==
              CheckoutPaymentMethod.bankTransfer) ...[
            const SizedBox(height: 10),
            _buildBankSelector(),
          ],
        ],
      ),
    );
  }

  static const _kBankOptions = [
    {'code': 'bca', 'label': 'BCA'},
    {'code': 'bni', 'label': 'BNI'},
    {'code': 'bri', 'label': 'BRI'},
    {'code': 'echannel', 'label': 'Mandiri'},
    {'code': 'permata', 'label': 'Permata'},
    {'code': 'cimb', 'label': 'CIMB'},
  ];

  Widget _buildBankSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _kBankOptions.map((b) {
        final isActive = _viewModel.selectedBank == b['code'];
        return GestureDetector(
          onTap: () => _viewModel.selectBank(b['code']!),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.maroon.withValues(alpha: 0.1)
                  : AppColors.bgCanvas,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isActive ? AppColors.maroon : AppColors.lightBorder,
                width: isActive ? 1.5 : 1,
              ),
            ),
            child: Text(
              b['label']!,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                color: isActive ? AppColors.maroon : AppColors.greyText,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // --- Widget: Ringkasan Biaya ---
  Widget _buildPriceSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'RINCIAN PEMBAYARAN',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          _buildPriceRow(
            '${_viewModel.ticketQuantity} x ${_viewModel.isPresaleMode && _viewModel.selectedPresaleTier != null ? _viewModel.selectedPresaleTier!.tierName : (_viewModel.selectedTicketType == 0 ? "Tiket Presale" : "Tiket Reguler")}',
            _viewModel.formatRupiah(_viewModel.totalAmount),
          ),
          _buildPriceRow('Biaya Admin Platform', 'Gratis (Rp 0)'),
          if (_discount > 0)
            _buildPriceRow(
              'Diskon Kupon (${_selectedCoupon?.code ?? ""})',
              '- ${_viewModel.formatRupiah(_discount)}',
              valueColor: const Color(0xFF047857),
            ),
          const Divider(color: AppColors.border, height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Biaya',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMain,
                ),
              ),
              Text(
                _viewModel.formatRupiah(_finalTotal),
                style: GoogleFonts.lora(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.maroon,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 11, color: AppColors.textMuted)),
          Text(value,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? AppColors.textMain)),
        ],
      ),
    );
  }

  // --- Widget: Tombol Submit ---
  Widget _buildSubmitButton() {
    final isSoldOut = _viewModel.isSoldOut ||
        (_viewModel.isPresaleMode && _viewModel.selectedPresaleTier == null);
    final canSubmit =
        !isSoldOut && _viewModel.ticketQuantity > 0 && !_viewModel.isSubmitting;

    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: !canSubmit
            ? null
            : () async {
                if (!(_formKey.currentState?.validate() ?? false)) return;

                final buyerName = _nameController.text.trim();
                final buyerEmail = _emailController.text.trim();
                final buyerPhone = _phoneController.text.trim();

                final ticketTypeName = _viewModel.isPresaleMode &&
                        _viewModel.selectedPresaleTier != null
                    ? _viewModel.selectedPresaleTier!.tierName
                    : (_viewModel.selectedTicketType == 0
                        ? 'Presale'
                        : 'Reguler');

                if (!mounted) return;
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => const Center(
                    child: CircularProgressIndicator(color: AppColors.maroon),
                  ),
                );

                final result = await _viewModel.submitCheckout(
                  customerName: buyerName,
                  customerEmail: buyerEmail,
                  customerPhone: buyerPhone,
                  eventTitle: widget.eventTitle,
                  eventId: widget.eventId,
                  couponCode: _selectedCoupon?.code,
                  userId: UserSession.instance.userId,
                );

                if (!mounted) return;
                Navigator.pop(context);

                if (result != null && result['quota_exceeded'] == true) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: const Color(0xFFDC2626),
                      content: Text(
                        result['error']?.toString() ??
                            'Kuota presale telah habis. Sistem telah mengalihkan ke tier berikutnya.',
                        style: GoogleFonts.plusJakartaSans(
                            color: Colors.white, fontSize: 12),
                      ),
                    ),
                  );
                  return;
                }

                final chargeResult =
                    result?['charge_result'] as Map<String, dynamic>?;

                // Tangani kegagalan charge / validasi kupon
                if (chargeResult?['error'] == true) {
                  showDialog(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Pembayaran Gagal'),
                      content: Text(
                        chargeResult?['message'] as String? ??
                            'Terjadi kesalahan saat memproses pembayaran tiket.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  );
                  return;
                }

                final finalOrderId = result?['order_id'] as String? ?? '';
                final isQris = result?['is_qris'] as bool? ?? true;
                final isCash = result?['is_cash'] as bool? ?? false;
                final badgeText =
                    '${_viewModel.ticketQuantity} x ${_viewModel.selectedTicketType == 0 ? "Presale" : "Reguler"}';
                final paidAmount =
                    (chargeResult?['gross_amount'] as num?)?.toInt() ??
                        _finalTotal;

                final qrisData = QrisPaymentData.fromMap(chargeResult);
                final effectiveQrUrl = qrisData.qrCodeUrl ??
                    chargeResult?['qr_code_url'] as String? ??
                    chargeResult?['qr_url'] as String?;
                final effectiveQrString =
                    qrisData.qrString ?? chargeResult?['qr_string'] as String?;

                final eTicketView = StrukTiketView(
                  bookingId: 'RBR-TKT-${DateTime.now().millisecondsSinceEpoch}',
                  eventTitle: widget.eventTitle,
                  category: widget.category,
                  eventTime: widget.time,
                  eventLocation: widget.location,
                  buyerName: buyerName,
                  buyerEmail: buyerEmail,
                  buyerPhone: buyerPhone,
                  ticketType: ticketTypeName,
                  ticketCount: _viewModel.ticketQuantity,
                  totalPrice: _viewModel.formatRupiah(paidAmount),
                  paymentMethod: _viewModel.selectedPaymentMethod.label,
                );

                if (isCash) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => eTicketView,
                    ),
                  );
                } else if (isQris) {
                  DateTime? createdAt;
                  DateTime? expiredAt;
                  if (chargeResult?['created_at'] != null) {
                    createdAt = DateTime.tryParse(
                        chargeResult!['created_at'].toString());
                  }
                  if (chargeResult?['expired_at'] != null) {
                    expiredAt = DateTime.tryParse(
                        chargeResult!['expired_at'].toString());
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => QrisPaymentView(
                        title: 'Instruksi Pembayaran QRIS',
                        orderNumber: finalOrderId,
                        badgeText: badgeText,
                        totalAmount: _viewModel.formatRupiah(paidAmount),
                        rawAmount: paidAmount,
                        qrUrl: effectiveQrUrl,
                        qrString: effectiveQrString,
                        buttonLabel: 'CEK STATUS PEMBAYARAN',
                        nextScreen: eTicketView,
                        eventId: widget.eventId,
                        ticketQuantity: _viewModel.ticketQuantity,
                        customerName: buyerName,
                        customerEmail: buyerEmail,
                        createdAt: createdAt,
                        expiredAt: expiredAt,
                      ),
                    ),
                  );
                } else {
                  DateTime? createdAt;
                  DateTime? expiredAt;
                  if (chargeResult?['created_at'] != null) {
                    createdAt = DateTime.tryParse(
                        chargeResult!['created_at'].toString());
                  }
                  if (chargeResult?['expired_at'] != null) {
                    expiredAt = DateTime.tryParse(
                        chargeResult!['expired_at'].toString());
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => VaPaymentView(
                        title: 'Instruksi Pembayaran VA',
                        orderNumber: finalOrderId,
                        badgeText: badgeText,
                        totalAmount: _viewModel.formatRupiah(paidAmount),
                        rawAmount: paidAmount,
                        vaNumber: chargeResult?['va_number'] as String? ??
                            chargeResult?['permata_va_number'] as String? ??
                            '—',
                        bankName:
                            '${(chargeResult?['bank'] ?? _viewModel.selectedBank).toString().toUpperCase()} Virtual Account',
                        billerCode: chargeResult?['biller_code'] as String?,
                        billKey: chargeResult?['bill_key'] as String?,
                        buttonLabel: 'CEK STATUS PEMBAYARAN',
                        nextScreen: eTicketView,
                        eventId: widget.eventId,
                        ticketQuantity: _viewModel.ticketQuantity,
                        customerName: buyerName,
                        customerEmail: buyerEmail,
                        createdAt: createdAt,
                        expiredAt: expiredAt,
                      ),
                    ),
                  );
                }
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: isSoldOut ? Colors.grey.shade400 : AppColors.maroon,
          disabledBackgroundColor: Colors.grey.shade300,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: isSoldOut ? 0 : 2,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              isSoldOut ? 'TIKET HABIS' : 'KONFIRMASI BAYAR',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              isSoldOut ? Icons.block_rounded : Icons.arrow_forward_rounded,
              color: Colors.white,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
