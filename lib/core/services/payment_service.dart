import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_app/core/config/api_config.dart';
import 'package:mobile_app/core/services/user_session.dart';

class PaymentService {
  static Map<String, String> _jsonHeaders() {
    final token = UserSession.instance.token;
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  /// Memanggil endpoint POST /api/payment/charge via Midtrans Core API
  static Future<Map<String, dynamic>?> createCharge({
    required String orderId,
    required int grossAmount,
    required String customerName,
    String? customerEmail,
    String? customerPhone,
    required String paymentType, // 'qris' atau 'bank_transfer'
    String bank = 'bca', // 'bca', 'bni', 'bri', 'mandiri', 'permata'
    String orderType = 'kedai', // 'kedai' or 'ticket'
    int? eventId,
    List<Map<String, dynamic>>? items,
    String? couponCode,
    dynamic userId,
    String? ticketType,
    int? quantity,
  }) async {
    try {
      final url = Uri.parse(ApiConfig.paymentChargeUrl);
      final cleanName = customerName.trim();
      final cleanEmail = (customerEmail ?? '').trim();
      final cleanPhone = (customerPhone ?? '').trim();
      final cleanTicketType = (ticketType ?? '').trim();
      final payload = {
        'order_id': orderId,
        'gross_amount': grossAmount,
        'customer_name': cleanName,
        'nama_pemesan': cleanName,
        'customer_email': cleanEmail,
        'email_pemesan': cleanEmail,
        'customer_phone': cleanPhone,
        'no_whatsapp': cleanPhone,
        'payment_type': paymentType,
        'bank': bank,
        'order_type': orderType,
        if (eventId != null) 'event_id': eventId,
        if (cleanTicketType.isNotEmpty) 'jenis_tiket': cleanTicketType,
        if (cleanTicketType.isNotEmpty) 'tier_name': cleanTicketType,
        if (quantity != null) 'quantity': quantity,
        if (items != null) 'items': items,
        if (couponCode != null && couponCode.isNotEmpty)
          'coupon_code': couponCode,
        if ((userId ?? UserSession.instance.userId) != null)
          'user_id': userId ?? UserSession.instance.userId,
      };

      final response = await http
          .post(
            url,
            headers: _jsonHeaders(),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        if (data['success'] == true && data['data'] != null) {
          return data['data'];
        }
      } else {
        if (data is Map<String, dynamic> && data['success'] == false) {
          return {
            'error': true,
            'message': data['message'] ?? 'Pembayaran gagal diproses',
          };
        }
      }
      return null;
    } catch (e) {
      debugPrint('[PaymentService] createCharge error: $e');
      return null;
    }
  }

  static String? lastErrorMessage;

  /// Membuat transaksi Midtrans Snap. Redirect URL ini dibuka di WebView
  /// agar aplikasi dapat menangkap finish URL lalu menyinkronkan status order.
  static Future<Map<String, dynamic>?> createSnapTransaction({
    required String orderId,
    required int grossAmount,
    required String customerName,
    String? customerEmail,
    String? customerPhone,
    String orderType = 'kedai',
    int? eventId,
    List<Map<String, dynamic>>? items,
    String? couponCode,
    dynamic userId,
    String? ticketType,
    int? quantity,
  }) async {
    lastErrorMessage = null;
    try {
      final cleanName = customerName.trim();
      final cleanEmail = (customerEmail ?? '').trim();
      final cleanPhone = (customerPhone ?? '').trim();
      final cleanTicketType = (ticketType ?? '').trim();
      final response = await http
          .post(
            Uri.parse(ApiConfig.paymentSnapUrl),
            headers: _jsonHeaders(),
            body: jsonEncode({
              'order_id': orderId,
              'gross_amount': grossAmount,
              'customer_name': cleanName,
              'nama_pemesan': cleanName,
              'customer_email': cleanEmail,
              'email_pemesan': cleanEmail,
              'customer_phone': cleanPhone,
              'no_whatsapp': cleanPhone,
              'order_type': orderType,
              if (eventId != null) 'event_id': eventId,
              if (cleanTicketType.isNotEmpty) 'jenis_tiket': cleanTicketType,
              if (cleanTicketType.isNotEmpty) 'tier_name': cleanTicketType,
              if (quantity != null) 'quantity': quantity,
              if (items != null) 'items': items,
              if (couponCode != null && couponCode.isNotEmpty)
                'coupon_code': couponCode,
              if ((userId ?? UserSession.instance.userId) != null)
                'user_id': userId ?? UserSession.instance.userId,
            }),
          )
          .timeout(const Duration(seconds: 15));
      final decoded = jsonDecode(response.body);
      if (response.statusCode == 200 &&
          decoded is Map<String, dynamic> &&
          decoded['success'] == true) {
        final data = decoded['data'];
        return data is Map<String, dynamic> ? data : decoded;
      }
      if (decoded is Map<String, dynamic> && decoded['message'] != null) {
        lastErrorMessage = decoded['message'].toString();
      } else {
        lastErrorMessage = 'HTTP ${response.statusCode}';
      }
    } catch (e) {
      lastErrorMessage = e.toString();
      debugPrint('[PaymentService] createSnapTransaction error: $e');
    }
    return null;
  }

  /// Cek status transaksi via backend GET /api/payment/status/:orderId
  static Future<Map<String, dynamic>?> checkPaymentStatus(
      String orderId) async {
    try {
      final baseUri = Uri.parse(ApiConfig.paymentStatusUrl(orderId));
      final url = baseUri.replace(
        queryParameters: {
          ...baseUri.queryParameters,
          '_ts': DateTime.now().millisecondsSinceEpoch.toString(),
        },
      );
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['status'] != null) {
          return data['status'];
        }
      }
      return null;
    } catch (e) {
      debugPrint('[PaymentService] checkPaymentStatus error: $e');
      return null;
    }
  }

  /// Mengecek status order kedai langsung ke Midtrans melalui backend.
  static Future<Map<String, dynamic>?> checkKedaiOrderStatus(
      String orderCode) async {
    try {
      final baseUri = Uri.parse(ApiConfig.kedaiOrderCheckStatusUrl(orderCode));
      final url = baseUri.replace(
        queryParameters: {
          ...baseUri.queryParameters,
          '_ts': DateTime.now().millisecondsSinceEpoch.toString(),
        },
      );
      final response = await http
          .get(url, headers: _jsonHeaders())
          .timeout(const Duration(seconds: 15));
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && response.statusCode == 200) {
        return decoded;
      }
    } catch (e) {
      debugPrint('[PaymentService] checkKedaiOrderStatus error: $e');
    }
    return null;
  }

  /// Simulasi webhook pembayaran berhasil (Settlement) untuk testing offline / simulator lokal
  static Future<bool> simulateSettlement({
    required String orderId,
    required int grossAmount,
    String paymentType = 'qris',
  }) async {
    try {
      final url = Uri.parse(ApiConfig.paymentNotificationUrl);
      final payload = {
        'order_id': orderId,
        'transaction_status': 'settlement',
        'fraud_status': 'accept',
        'payment_type': paymentType,
        'gross_amount': grossAmount.toString(),
      };

      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 10));

      return response.statusCode == 200;
    } catch (e) {
      // ignore: avoid_print
      debugPrint('[PaymentService] simulateSettlement error: $e');
      return false;
    }
  }
}
