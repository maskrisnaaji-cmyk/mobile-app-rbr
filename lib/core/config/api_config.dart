import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  /// Base URL backend Express.js
  /// Jika BACKEND_URL diisi pada mobile-app-rbr/.env, nilai itu dipakai.
  /// Contoh HP fisik: http://192.168.1.10:5000/api
  static String get baseUrl {
    const String apiEnv = String.fromEnvironment('API_URL');
    if (apiEnv.isNotEmpty) {
      final clean = apiEnv.trim().replaceAll(RegExp(r'/+$'), '');
      if (clean.isNotEmpty) {
        return clean.endsWith('/api') ? clean : '$clean/api';
      }
    }

    String resolved = 'https://backend-rbr-rho.vercel.app/api';
    try {
      if (dotenv.isInitialized) {
        final configured = dotenv.env['BACKEND_URL']?.trim();
        if (configured != null && configured.isNotEmpty) {
          resolved = configured.replaceFirst(RegExp(r'/$'), '');
        }
      }
    } catch (_) {}

    final uri = Uri.tryParse(resolved);
    if (uri != null) {
      if (kIsWeb) {
        if (uri.host == '10.0.2.2' || uri.host == '127.0.0.1') {
          return uri.replace(host: 'localhost').toString();
        }
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        if (uri.host == 'localhost' || uri.host == '127.0.0.1') {
          return uri.replace(host: '10.0.2.2').toString();
        }
      }
    }

    return resolved;
  }

  /// Server origin tanpa suffix /api (misal: http://localhost:5000)
  static String get serverOrigin => baseUrl.replaceAll(RegExp(r'/api/?$'), '');

  /// Resolves relative path (misal /uploads/...) atau URL localhost/10.0.2.2 menjadi URL yang aman untuk platform aktif
  static String resolveUrl(String? path) {
    if (path == null || path.trim().isEmpty) return '';
    final normalized = path.trim().replaceAll('\\', '/');
    if (normalized.startsWith('http://') || normalized.startsWith('https://')) {
      final uri = Uri.tryParse(normalized);
      if (uri != null &&
          (uri.host == 'localhost' ||
              uri.host == '127.0.0.1' ||
              uri.host == '10.0.2.2')) {
        final targetHost = (!kIsWeb &&
                defaultTargetPlatform == TargetPlatform.android)
            ? '10.0.2.2'
            : 'localhost';
        return uri.replace(host: targetHost).toString();
      }
      return normalized;
    }
    final clean = normalized.startsWith('/') ? normalized : '/$normalized';
    return '$serverOrigin$clean';
  }

  /// Alias untuk resolusi URL media (gambar & PDF)
  static String resolveMediaUrl(String? path) => resolveUrl(path);

  /// Mengekstrak parameter `?file=` yang valid untuk endpoint `/view-pdf`
  /// (mendukung path lokal `/uploads/...` maupun URL penuh Vercel Blob `https://...blob.vercel-storage.com/...`).
  static String? extractPdfViewerFileParam(String? rawUrl) {
    if (rawUrl == null) return null;
    final trimmed = rawUrl.trim().replaceAll('\\', '/');
    if (trimmed.isEmpty) return null;

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      final uri = Uri.tryParse(trimmed);
      if (uri == null) return null;

      final isVercelBlob = uri.scheme == 'https' &&
          (uri.host == 'blob.vercel-storage.com' ||
              uri.host.endsWith('.blob.vercel-storage.com'));
      if (isVercelBlob && uri.path.toLowerCase().endsWith('.pdf')) {
        return trimmed;
      }

      final configuredHost = Uri.tryParse(serverOrigin)?.host;
      final isBackendHost = uri.host == 'localhost' ||
          uri.host == '127.0.0.1' ||
          uri.host == '10.0.2.2' ||
          (configuredHost != null && uri.host == configuredHost);
      if (!isBackendHost) return null;

      String decodedPath = uri.path;
      try {
        decodedPath = Uri.decodeFull(uri.path);
      } catch (_) {}

      if (decodedPath.startsWith('/uploads/') &&
          decodedPath.toLowerCase().endsWith('.pdf')) {
        return decodedPath;
      }
      return null;
    }

    String decoded = trimmed;
    try {
      decoded = Uri.decodeFull(trimmed);
    } catch (_) {}

    if (decoded.startsWith('uploads/')) {
      decoded = '/$decoded';
    } else if (!decoded.startsWith('/')) {
      decoded = '/uploads/efaksimili/$decoded';
    }

    if (decoded.startsWith('/uploads/') &&
        decoded.toLowerCase().endsWith('.pdf')) {
      return decoded;
    }
    return null;
  }

  /// Membentuk URL viewer PDF (`/view-pdf?file=...`) jika sumber adalah `/uploads/...` atau Vercel Blob PDF.
  static String? buildPdfViewerUrl(String? rawUrl) {
    final fileParam = extractPdfViewerFileParam(rawUrl);
    if (fileParam == null) return null;
    return '$serverOrigin/view-pdf?file=${Uri.encodeComponent(fileParam)}';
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
  static String get userProfileUrl => '$baseUrl/users/profile';
}
