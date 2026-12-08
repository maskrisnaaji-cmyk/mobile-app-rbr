import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;
import 'package:mobile_app/core/config/api_config.dart';
import 'package:mobile_app/core/services/api_logger.dart';
import 'package:mobile_app/core/services/user_session.dart';
import 'package:mobile_app/features/profil/models/profil_model.dart';

/// Kontrak repositori untuk fitur profil pengguna dan pusat bantuan.
abstract class ProfilRepository {
  Future<UserProfileModel> getUserProfile();
  Future<void> updateProfile({
    required String name,
    String? email,
    String? photoUrl,
  });
  Future<void> logout();
  List<FaqItemModel> getFaqList();
  NotificationPreferencesModel getNotificationPreferences();
  Future<void> saveNotificationPreferences(
      NotificationPreferencesModel preferences);
  Future<void> changePassword({
    required String newPassword,
  });
}

/// Implementasi [ProfilRepository] yang berinteraksi dengan [UserSession] dan penyimpanan lokal.
class ProfilRepositoryImpl implements ProfilRepository {
  NotificationPreferencesModel _preferences =
      const NotificationPreferencesModel();

  @override
  Future<UserProfileModel> getUserProfile() async {
    final session = UserSession.instance;
    if (!session.isInitialized) {
      await session.init();
    }

    final firebaseUser = FirebaseAuth.instance.currentUser;
    final activeEmail = session.email.trim().isNotEmpty
        ? session.email.trim()
        : (firebaseUser?.email?.trim() ?? '');
    final activeName = session.name.trim().isNotEmpty
        ? session.name.trim()
        : (firebaseUser?.displayName?.trim() ?? '');
    final activeUserId = session.userId?.toString().trim() ?? '';

    try {
      final queryParams = <String, String>{};
      if (activeEmail.isNotEmpty) {
        queryParams['email'] = activeEmail;
      } else if (activeUserId.isNotEmpty) {
        queryParams['userId'] = activeUserId;
      }
      if (activeName.isNotEmpty) {
        queryParams['name'] = activeName;
      }

      if (queryParams.isNotEmpty) {
        final uri = Uri.parse('${ApiConfig.baseUrl}/users/realtime-profile')
            .replace(queryParameters: queryParams);
        final response = await http.get(uri).timeout(const Duration(seconds: 8));
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          final user = (data['user'] as Map<String, dynamic>?) ?? {};
          final stats = (data['stats'] as Map<String, dynamic>?) ?? {};

          final name = (user['name']?.toString().trim().isNotEmpty == true)
              ? user['name'].toString().trim()
              : (activeName.isNotEmpty ? activeName : 'Anggota RBR');
          final email = (user['email']?.toString().trim().isNotEmpty == true)
              ? user['email'].toString().trim()
              : activeEmail;
          final memberCode =
              (user['member_code']?.toString().trim().isNotEmpty == true)
                  ? user['member_code'].toString().trim()
                  : _memberIdFor(user['id'] ?? activeUserId, email);

          List<Map<String, dynamic>> toMapList(dynamic raw) {
            if (raw is List) {
              return raw
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
            }
            return const [];
          }

          return UserProfileModel(
            name: name,
            email: email,
            initials: _computeInitials(name),
            photoUrl: session.photoUrl ?? firebaseUser?.photoURL,
            memberId: memberCode,
            borrowedBooksCount: (stats['borrowedCount'] as num?)?.toInt() ?? 0,
            culturalAgendasCount: (stats['eventCount'] as num?)?.toInt() ?? 0,
            favoriteCollectionsCount:
                (stats['favoriteCount'] as num?)?.toInt() ?? 0,
            reviewsCount: (stats['reviewCount'] as num?)?.toInt() ?? 0,
            borrowings: toMapList(data['borrowings']),
            favorites: toMapList(data['favorites']),
            reviews: toMapList(data['reviews']),
            orders: toMapList(data['orders']),
            tickets: toMapList(data['tickets']),
            avgRating: (data['avgRating'] as num?)?.toDouble() ?? 0.0,
            totalLikes: (data['totalLikes'] as num?)?.toInt() ?? 0,
          );
        }
      }
    } catch (_) {
      // Fallback ke data sesi lokal dengan statistik 0 jika jaringan gagal
    }

    final fallbackName = activeName.isNotEmpty ? activeName : session.name;
    final fallbackEmail = activeEmail.isNotEmpty ? activeEmail : session.email;
    return UserProfileModel(
      name: fallbackName,
      email: fallbackEmail,
      initials: _computeInitials(fallbackName),
      photoUrl: session.photoUrl ?? firebaseUser?.photoURL,
      memberId: _memberIdFor(session.userId, fallbackEmail),
    );
  }

  String _computeInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'RB';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _memberIdFor(dynamic userId, String email) {
    final id = userId?.toString().trim();
    if (id != null && id.isNotEmpty) return 'RBR-$id';
    final normalizedEmail = email.trim().toLowerCase();
    final checksum = normalizedEmail.codeUnits
        .fold<int>(0, (sum, code) => (sum * 31 + code) % 1000000);
    return 'RBR-${checksum.toString().padLeft(6, '0')}';
  }

  @override
  Future<void> updateProfile({
    required String name,
    String? email,
    String? photoUrl,
  }) async {
    final session = UserSession.instance;
    if (!session.isInitialized) {
      await session.init();
    }

    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw Exception('Nama lengkap tidak boleh kosong.');
    }

    final firebaseUser = FirebaseAuth.instance.currentUser;
    final currentEmail = session.email.trim().isNotEmpty
        ? session.email.trim()
        : (firebaseUser?.email?.trim() ?? '');
    final targetEmail =
        (email != null && email.trim().isNotEmpty) ? email.trim() : currentEmail;

    String resolvedName = trimmedName;
    String? resolvedEmail = targetEmail.isNotEmpty ? targetEmail : null;

    final token = session.token?.trim();
    final payload = <String, dynamic>{
      'name': trimmedName,
      if (targetEmail.isNotEmpty) 'email': targetEmail,
      if (currentEmail.isNotEmpty) 'currentEmail': currentEmail,
      if (session.userId != null) 'userId': session.userId,
    };

    final uri = Uri.parse(ApiConfig.userProfileUrl);
    final headers = {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
    final bodyStr = jsonEncode(payload);

    debugPrint('[EditProfil] Request: PUT $uri');
    ApiLogger.logRequest('PUT', uri, headers: headers, body: bodyStr);

    final response = await http
        .put(
          uri,
          headers: headers,
          body: bodyStr,
        )
        .timeout(const Duration(seconds: 8));

    ApiLogger.logResponse(response.statusCode, uri, body: response.body);

    Map<String, dynamic>? body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } catch (_) {}

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body?['message']?.toString() ?? 'Gagal memperbarui profil di server.',
      );
    }

    final userData = body?['user'];
    if (userData is Map) {
      final serverName = userData['name']?.toString().trim();
      final serverEmail = userData['email']?.toString().trim();
      if (serverName != null && serverName.isNotEmpty) {
        resolvedName = serverName;
      }
      if (serverEmail != null && serverEmail.isNotEmpty) {
        resolvedEmail = serverEmail;
      }
    }

    if (firebaseUser != null &&
        firebaseUser.displayName?.trim() != resolvedName) {
      try {
        await firebaseUser.updateDisplayName(resolvedName);
      } catch (_) {}
    }

    await UserSession.instance.updateUser(
      name: resolvedName,
      email: resolvedEmail,
      photoUrl: photoUrl,
    );
  }

  @override
  Future<void> logout() async {
    await UserSession.instance.clearSession();
  }

  @override
  List<FaqItemModel> getFaqList() {
    return const [
      FaqItemModel(
        question: 'Bagaimana cara meminjam buku fisik di Salon Pustaka?',
        answer:
            'Tunjukkan kartu anggota pustaka digital di tab Profil kepada pustakawan di Meja Sirkulasi Lt. 1. Anggota terdaftar dapat meminjam hingga 2 buku fisik sekaligus dengan masa pinjam 14 hari kalender.',
      ),
      FaqItemModel(
        question:
            'Apakah naskah kuno & e-faksimili langka dapat dibawa pulang?',
        answer:
            'Naskah kuno berstatus cagar budaya dan e-faksimili langka hanya dapat diteliti di Ruang Preservasi Lt. 2 Rumah Budaya Ratna dengan perlengkapan sarung tangan yang disediakan pengelola.',
      ),
      FaqItemModel(
        question: 'Bagaimana cara mendaftar agenda lokakarya budaya?',
        answer:
            'Buka tab "Agenda", pilih lokakarya yang diinginkan, pilih jenis tiket (Presale/Reguler), dan selesaikan transaksi melalui instruksi QRIS Nasional atau Virtual Account.',
      ),
      FaqItemModel(
        question: 'Berapa jam operasional Pustaka & Kedai Kopi Ratna?',
        answer:
            'Selasa s/d Minggu beroperasi pukul 09.00 - 21.00 WIB. Hari Senin tutup berkala untuk konservasi, restorasi buku kuno, dan pemeliharaan fasilitas salon.',
      ),
      FaqItemModel(
        question: 'Bagaimana mekanisme donasi buku atau manuskrip keluarga?',
        answer:
            'Kami menyambut kurasi naskah budaya dan buku sejarah lokal. Silakan kirimkan foto naskah beserta deskripsi singkat melalui WhatsApp kurator untuk jadwal temu telaah kuratorial.',
      ),
    ];
  }

  @override
  NotificationPreferencesModel getNotificationPreferences() {
    return _preferences;
  }

  @override
  Future<void> saveNotificationPreferences(
      NotificationPreferencesModel preferences) async {
    _preferences = preferences;
  }

  @override
  Future<void> changePassword({
    required String newPassword,
  }) async {
    // Simulasi pembaruan kata sandi akun
    await Future.delayed(const Duration(milliseconds: 300));
  }
}
