import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  /// Base URL backend Express.js
  /// Jika BACKEND_URL diisi pada mobile-app-rbr/.env, nilai itu dipakai.
  /// Contoh HP fisik: http://192.168.1.10:5000/api
  static String get baseUrl {
    String resolved = 'http://localhost:5000/api';
    try {
      final configured = dotenv.env['BACKEND_URL']?.trim();
      if (configured != null && configured.isNotEmpty) {
        resolved = configured.replaceFirst(RegExp(r'/$'), '');
      }
    } catch (_) {}

    if (!kIsWeb) {
      try {
        if (Platform.isAndroid) {
          final uri = Uri.tryParse(resolved);
          if (uri != null &&
              (uri.host == 'localhost' || uri.host == '127.0.0.1')) {
            return uri.replace(host: '10.0.2.2').toString();
          }
        }
      } catch (_) {}
    }

    return resolved;
  }

  /// Server origin tanpa suffix /api (misal: http://localhost:5000)
  static String get serverOrigin => baseUrl.replaceAll(RegExp(r'/api/?$'), '');

  /// Resolves relative path (misal /uploads/...) menjadi URL lengkap
  static String resolveUrl(String? path) {
    if (path == null || path.trim().isEmpty) return '';
    final trimmed = path.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final clean = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$serverOrigin$clean';
  }

  /// Google OAuth Client ID dibaca secara dinamis dari file .env (dotenv.env['GOOGLE_CLIENT_ID'])
  static String get googleClientId {
    try {
      if (dotenv.isInitialized) {
        final val = dotenv.env['GOOGLE_CLIENT_ID'];
        if (val != null && val.trim().isNotEmpty) return val.trim();
      }
    } catch (_) {}
    return '561060062269-aecas36lfi3o4u58tn14r2h3hf2f2cvv.apps.googleusercontent.com';
  }

  static String get menusUrl => '$baseUrl/menus';
  static String get eventsUrl => '$baseUrl/events';
  static String get workshopProposalUrl => '$baseUrl/events/workshop-proposal';
  static String get booksUrl => '$baseUrl/books';
  static String get couponsUrl => '$baseUrl/coupons';
  static String get registerUrl => '$baseUrl/auth/register';
  static String get loginUrl => '$baseUrl/auth/login';
  static String get googleLoginUrl => '$baseUrl/auth/google-login';
  static String get forgotPasswordUrl => '$baseUrl/auth/forgot-password';
  static String get verifyResetAccountUrl =>
      '$baseUrl/auth/verify-reset-account';
  static String get resetPasswordDirectUrl =>
      '$baseUrl/auth/reset-password-direct';
  static String get aiChatUrl => '$baseUrl/ai/chat';
  static String get paymentChargeUrl => '$baseUrl/payment/charge';
  static String get paymentSnapUrl => '$baseUrl/payment/transaction';
  static String get paymentNotificationUrl => '$baseUrl/payment/notification';
  static String paymentStatusUrl(String orderId) =>
      '$baseUrl/payment/status/$orderId';

  static String get kedaiMenusUrl => '$baseUrl/kedai/menus';
  static String get kedaiOrdersUrl => '$baseUrl/kedai/orders';
  static String get kedaiTablesUrl => '$baseUrl/kedai/tables';
  static String kedaiOrderPayUrl(String orderCode) =>
      '$baseUrl/kedai/orders/$orderCode/pay';
  static String kedaiOrderCheckStatusUrl(String orderCode) =>
      '$baseUrl/kedai/orders/$orderCode/check-status';

  static String get notificationsUrl => '$baseUrl/notifications';
  static String get notificationsReadAllUrl =>
      '$baseUrl/notifications/read-all';
  static String notificationReadUrl(dynamic id) =>
      '$baseUrl/notifications/$id/read';
  static String get notificationsSimulateUrl =>
      '$baseUrl/notifications/simulate';
}
