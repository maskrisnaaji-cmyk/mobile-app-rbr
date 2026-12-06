import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_app/core/config/api_config.dart';
import 'package:mobile_app/core/services/payment_service.dart';
import 'package:mobile_app/core/services/user_session.dart';
import 'package:mobile_app/features/kedai_kopi/models/cart_item_model.dart';
import 'package:mobile_app/features/kedai_kopi/models/coupon_model.dart';
import 'package:mobile_app/features/kedai_kopi/models/menu_model.dart';
import 'package:mobile_app/features/kedai_kopi/models/table_model.dart';

/// Kontrak repositori untuk fitur Kedai Kopi
abstract class KedaiKopiRepository {
  /// Mengambil daftar menu kedai kopi dari backend
  Future<List<MenuModel>> getMenus();
  Future<List<CultureCoupon>> getCoupons();
  Future<KedaiTablesResult> getTables({String? email});
  Future<bool> releaseTable({required String tableNumber, String? email});

  /// Mengirim pesanan meja / charge transaksi kedai
  Future<Map<String, dynamic>?> submitOrder({
    required String orderId,
    required int grossAmount,
    required String customerName,
    required String paymentType,
    String bank = '',
    required List<CartItem> items,
    String? couponCode,
    dynamic userId,
  });

  Future<Map<String, dynamic>?> submitSnapOrder({
    required String orderId,
    required int grossAmount,
    required String customerName,
    required List<CartItem> items,
    String? couponCode,
    dynamic userId,
  });

  /// Mendaftarkan pesanan baru ke backend kedai (status: UNPAID)
  Future<Map<String, dynamic>?> createKedaiOrder({
    required String orderCode,
    String? tableNumber,
    String orderType = 'DINE IN',
    required List<CartItem> items,
    required int totalPrice,
    String paymentMethod = 'kasir',
  });

  /// Mengkonfirmasi pembayaran pesanan kedai (payment_status → PAID)
  Future<bool> confirmKedaiOrderPayment(String orderCode);
}

/// Implementasi [KedaiKopiRepository]
class KedaiKopiRepositoryImpl implements KedaiKopiRepository {
  @override
  Future<KedaiTablesResult> getTables({String? email}) async {
    final baseUri = Uri.parse(ApiConfig.kedaiTablesUrl);
    final cleanEmail = (email ?? UserSession.instance.userEmail).trim();
    final uri = cleanEmail.isNotEmpty
        ? baseUri.replace(queryParameters: {'email': cleanEmail})
        : baseUri;

    final response = await http.get(uri).timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw Exception('Gagal memuat meja (HTTP ${response.statusCode})');
    }
    final decoded = jsonDecode(response.body);
    final rows = decoded is Map<String, dynamic>
        ? decoded['data'] ?? decoded['tables']
        : decoded;
    final tables = rows is List
        ? rows
            .whereType<Map<String, dynamic>>()
            .map(KedaiTable.fromJson)
            .toList()
        : <KedaiTable>[];

    KedaiTable? activeTable;
    int availableCount = tables.where((t) => t.isAvailable).length;
    int totalCount = tables.isNotEmpty ? tables.length : 8;

    if (decoded is Map<String, dynamic>) {
      if (decoded['available_count'] != null) {
        availableCount =
            int.tryParse('${decoded['available_count']}') ?? availableCount;
      }
      if (decoded['total_count'] != null) {
        totalCount = int.tryParse('${decoded['total_count']}') ?? totalCount;
      }
      if (decoded['active_table'] is Map<String, dynamic>) {
        activeTable = KedaiTable.fromJson(
            decoded['active_table'] as Map<String, dynamic>);
      }
    }

    return KedaiTablesResult(
      tables: tables,
      availableCount: availableCount,
      totalCount: totalCount,
      activeTable: activeTable,
    );
  }

  @override
  Future<bool> releaseTable({required String tableNumber, String? email}) async {
    try {
      final token = UserSession.instance.token;
      final cleanEmail = (email ?? UserSession.instance.userEmail).trim();
      final response = await http
          .post(
            Uri.parse('${ApiConfig.kedaiTablesUrl}/release'),
            headers: {
              'Content-Type': 'application/json',
              if (token != null && token.isNotEmpty)
                'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'table_number': tableNumber,
              if (cleanEmail.isNotEmpty) 'email': cleanEmail,
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return decoded is Map<String, dynamic> && decoded['success'] == true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<MenuModel>> getMenus() async {
    final response = await http
        .get(Uri.parse(ApiConfig.kedaiMenusUrl))
        .timeout(const Duration(seconds: 8));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data
          .map((item) => MenuModel.fromJson(item as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Gagal memuat menu (HTTP ${response.statusCode})');
  }

  @override
  Future<List<CultureCoupon>> getCoupons() async {
    // Kirim query ?category=kedai ke API agar backend dapat pra-filter
    final uri = Uri.parse(ApiConfig.couponsUrl)
        .replace(queryParameters: {'category': 'kedai'});
    final response = await http.get(uri).timeout(const Duration(seconds: 8));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data
          .map((item) => CultureCoupon.fromJson(item as Map<String, dynamic>))
          .where((coupon) => coupon.status.toLowerCase() == 'aktif')
          // Filter ulang di sisi klien: hanya kupon yang applicable untuk kedai
          .where((coupon) {
        final scope = coupon.applicableTo.toLowerCase();
        if (scope == 'all' || scope.isEmpty) return coupon.isForKedai;
        return scope == 'kedai';
      }).toList();
    }
    throw Exception('Gagal memuat kupon (HTTP ${response.statusCode})');
  }

  @override
  Future<Map<String, dynamic>?> submitOrder({
    required String orderId,
    required int grossAmount,
    required String customerName,
    required String paymentType,
    String bank = '',
    required List<CartItem> items,
    String? couponCode,
    dynamic userId,
  }) async {
    return await PaymentService.createCharge(
      orderId: orderId,
      grossAmount: grossAmount,
      customerName: customerName,
      paymentType: paymentType,
      bank: bank,
      orderType: 'kedai',
      couponCode: couponCode,
      userId: userId,
      items: items
          .map((i) => {
                'id': i.name,
                'name': i.name,
                'price': i.price,
                'quantity': i.quantity,
              })
          .toList(),
    );
  }

  @override
  Future<Map<String, dynamic>?> submitSnapOrder({
    required String orderId,
    required int grossAmount,
    required String customerName,
    required List<CartItem> items,
    String? couponCode,
    dynamic userId,
  }) {
    return PaymentService.createSnapTransaction(
      orderId: orderId,
      grossAmount: grossAmount,
      customerName: customerName,
      orderType: 'kedai',
      couponCode: couponCode,
      userId: userId,
      items: items
          .map((i) => {
                'id': i.name,
                'name': i.name,
                'price': i.price,
                'quantity': i.quantity,
              })
          .toList(),
    );
  }

  @override
  Future<Map<String, dynamic>?> createKedaiOrder({
    required String orderCode,
    String? tableNumber,
    String orderType = 'DINE IN',
    required List<CartItem> items,
    required int totalPrice,
    String paymentMethod = 'kasir',
  }) async {
    try {
      final userId = UserSession.instance.userId;
      final token = UserSession.instance.token;
      final fbUser = FirebaseAuth.instance.currentUser;
      final email = (fbUser?.email ?? UserSession.instance.userEmail).trim();
      final name = (fbUser?.displayName ?? UserSession.instance.userName).trim();
      final payload = jsonEncode({
        'order_code': orderCode,
        'order_type': orderType,
        if (tableNumber != null && tableNumber.isNotEmpty)
          'table_number': tableNumber,
        'payment_method': paymentMethod,
        if (userId != null) 'user_id': userId,
        if (email.isNotEmpty) 'email': email,
        if (name.isNotEmpty) 'name': name,
        'items': items
            .map((i) => {
                  'name': i.name,
                  'quantity': i.quantity,
                  'price': i.price,
                })
            .toList(),
        'total_price': totalPrice,
      });

      final response = await http
          .post(
            Uri.parse(ApiConfig.kedaiOrdersUrl),
            headers: {
              'Content-Type': 'application/json',
              if (token != null && token.isNotEmpty)
                'Authorization': 'Bearer $token',
            },
            body: payload,
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      throw Exception(
        'Backend menolak pesanan (HTTP ${response.statusCode}): ${response.body}',
      );
    } catch (e) {
      // ignore: avoid_print
      print('[KedaiKopiRepository] createKedaiOrder error: $e');
      return null;
    }
  }

  @override
  Future<bool> confirmKedaiOrderPayment(String orderCode) async {
    try {
      final token = UserSession.instance.token;
      final response = await http.patch(
        Uri.parse(ApiConfig.kedaiOrderPayUrl(orderCode)),
        headers: {
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 10));

      // Konfirmasi status SETTLEMENT ke endpoint /api/payment/confirm
      try {
        await http.post(
          Uri.parse('${ApiConfig.baseUrl}/api/payment/confirm'),
          headers: {
            'Content-Type': 'application/json',
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'orderId': orderCode}),
        ).timeout(const Duration(seconds: 10));
      } catch (_) {}
      final body = response.body.isNotEmpty ? jsonDecode(response.body) : null;
      final success = response.statusCode == 200 &&
          body is Map<String, dynamic> &&
          body['success'] == true;

      if (!success) {
        // ignore: avoid_print
        print(
          '[KedaiKopiRepository] confirm payment failed '
          '(HTTP ${response.statusCode}): ${response.body}',
        );
      }
      return success;
    } catch (e) {
      // ignore: avoid_print
      print('[KedaiKopiRepository] confirm payment error: $e');
      return false;
    }
  }
}
