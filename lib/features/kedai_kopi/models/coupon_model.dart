import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:mobile_app/core/config/api_config.dart';

class CultureCoupon {
  final int id;
  final String code;
  final String description;
  final String status;
  final String theme;
  final String discountType; // 'percent' atau 'fixed'
  final int discountValue;
  final String targetMember; // 'all' atau 'verified'
  final String applicableTo; // 'all', 'kedai', atau 'agenda'

  const CultureCoupon({
    required this.id,
    required this.code,
    required this.description,
    required this.status,
    required this.theme,
    this.discountType = 'percent',
    this.discountValue = 0,
    this.targetMember = 'all',
    this.applicableTo = 'all',
  });

  bool get isVerifiedOnly =>
      targetMember.toLowerCase() == 'verified' ||
      targetMember.toLowerCase() == 'terverifikasi';

  /// Kupon khusus Kedai Kopi (applicable_to == 'kedai' atau theme mengandung 'amber'/'kedai')
  bool get isForKedai {
    final scope = applicableTo.toLowerCase();
    final t = theme.toLowerCase();
    if (scope == 'all' || scope.isEmpty) {
      // Jika scope 'all', cek tema sebagai tanda kedai
      return t.contains('amber') || t.contains('kedai');
    }
    return scope == 'kedai';
  }

  /// Kupon khusus Agenda / Tiket (applicable_to == 'agenda'/'event'/'tiket' atau theme mengandung 'maroon'/'agenda')
  bool get isForAgenda {
    final scope = applicableTo.toLowerCase();
    final t = theme.toLowerCase();
    if (scope == 'all' || scope == 'semua' || scope.isEmpty) {
      // Jika scope 'all', cek tema sebagai tanda agenda
      return t.contains('maroon') || t.contains('agenda');
    }
    return const {'agenda', 'event', 'tiket', 'ticket'}.contains(scope);
  }

  bool isApplicableTo(String orderType) {
    final scope = applicableTo.toLowerCase();
    final normalized = const {'ticket', 'tiket', 'event', 'agenda'}
            .contains(orderType.toLowerCase())
        ? 'agenda'
        : orderType.toLowerCase();
    final normalizedScope = const {'ticket', 'tiket', 'event', 'agenda'}
            .contains(scope)
        ? 'agenda'
        : scope;
    return normalizedScope == 'all' ||
        normalizedScope == 'semua' ||
        normalizedScope.isEmpty ||
        normalizedScope == normalized;
  }

  bool get isPercent =>
      discountType.toLowerCase() == 'percent' ||
      discountType.toLowerCase() == 'percentage' ||
      discountType == '%';

  /// Kompatibilitas mundur dengan kode lama
  int? get discountPercent => isPercent ? discountValue : null;
  int? get discountAmount => !isPercent ? discountValue : null;

  String get discountLabel {
    if (isPercent) {
      return '$discountValue% OFF';
    }
    return 'Rp ${_formatNumber(discountValue)}';
  }

  static String _formatNumber(int amount) {
    return amount.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  factory CultureCoupon.fromJson(Map<String, dynamic> json) {
    final description = (json['desc'] ?? json['description'] ?? '').toString();
    final percentMatch = RegExp(r'(\d+)\s*%').firstMatch(description);
    final amountMatch =
        RegExp(r'Rp\s*([\d.]+)', caseSensitive: false).firstMatch(description);

    String type = (json['discount_type'] ?? '').toString().toLowerCase();
    int value = int.tryParse(json['discount_value']?.toString() ?? '') ?? 0;

    // Fallback regex jika discount_type atau discount_value tidak ada
    if (type.isEmpty || value == 0) {
      if (percentMatch != null) {
        type = 'percent';
        value = int.tryParse(percentMatch.group(1)!) ?? 0;
      } else if (amountMatch != null) {
        type = 'fixed';
        value = int.tryParse(amountMatch.group(1)!.replaceAll('.', '')) ?? 0;
      } else {
        type = 'percent';
      }
    }

    final targetMember =
        (json['target_member'] ?? json['target'] ?? 'all').toString();
    final applicableTo = (json['applicable_to'] ?? json['order_type'] ?? 'all')
        .toString()
        .toLowerCase();

    return CultureCoupon(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      code: (json['code'] ?? '').toString().toUpperCase(),
      description: description,
      status: (json['status'] ?? 'Aktif').toString(),
      theme: (json['theme'] ?? 'maroon').toString(),
      discountType: type,
      discountValue: value,
      targetMember: targetMember,
      applicableTo: applicableTo,
    );
  }

  /// Menghitung diskon berdasarkan subtotal.
  /// Memastikan gross_amount minimal Rp 1 untuk validitas Midtrans.
  int discountFor(int subtotal) {
    if (subtotal <= 1) return 0;

    int discount;
    if (isPercent) {
      discount = (subtotal * discountValue) ~/ 100;
    } else {
      discount = discountValue;
    }

    // Maksimal diskon adalah subtotal - 1 agar gross_amount >= 1 (aturan Midtrans)
    final maxDiscount = subtotal - 1;
    return discount.clamp(0, maxDiscount);
  }

  /// Mengambil kupon aktif dari backend.
  ///
  /// [orderType] bisa berupa `'agenda'` (tiket agenda) atau `'kedai'` (kedai kopi).
  /// - Menambahkan query `?category=<orderType>` agar backend dapat pra-filter.
  /// - Tetap melakukan filter ulang di client menggunakan [isForAgenda] / [isForKedai]
  ///   sehingga kupon yang salah kategori tidak akan muncul meskipun backend
  ///   mengembalikan data yang tidak terduga.
  static Future<List<CultureCoupon>> fetchAll({String? orderType}) async {
    // Bangun URL dengan query parameter kategori jika tersedia
    final uri = orderType != null && orderType.isNotEmpty
        ? Uri.parse(ApiConfig.couponsUrl).replace(
            queryParameters: {'category': orderType},
          )
        : Uri.parse(ApiConfig.couponsUrl);

    final response = await http
        .get(uri)
        .timeout(const Duration(seconds: 8));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      final all = data
          .map((item) => CultureCoupon.fromJson(item as Map<String, dynamic>))
          .where((coupon) => coupon.status.toLowerCase() == 'aktif')
          .toList();

      // Filter ulang di sisi klien sesuai orderType
      if (orderType == null || orderType.isEmpty) {
        return all;
      }
      final normalized = orderType.toLowerCase() == 'ticket'
          ? 'agenda'
          : orderType.toLowerCase();
      if (normalized == 'agenda') {
        // Tampilkan hanya kupon yang berlaku untuk agenda
        // (scope 'all'/'semua' dengan tema maroon/agenda juga diterima)
        return all.where((c) {
          final scope = c.applicableTo.toLowerCase();
          if (scope == 'all' || scope == 'semua' || scope.isEmpty) {
            return c.isForAgenda;
          }
          return const {'agenda', 'event', 'tiket', 'ticket'}.contains(scope);
        }).toList();
      } else if (normalized == 'kedai') {
        // Tampilkan hanya kupon yang berlaku untuk kedai
        // (scope 'all'/'semua' dengan tema amber/kedai juga diterima)
        return all.where((c) {
          final scope = c.applicableTo.toLowerCase();
          if (scope == 'all' || scope == 'semua' || scope.isEmpty) {
            return c.isForKedai;
          }
          return scope == 'kedai';
        }).toList();
      }
      // Fallback: filter via isApplicableTo
      return all
          .where((coupon) => coupon.isApplicableTo(orderType))
          .toList();
    }
    return [];
  }
}
