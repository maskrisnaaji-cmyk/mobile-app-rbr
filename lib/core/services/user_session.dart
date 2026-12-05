import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mobile_app/core/utils/session_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Central Session & State Management for logged-in user in Rumah Budaya Ratna
class UserSession extends ChangeNotifier {
  static final UserSession instance = UserSession._internal();
  factory UserSession() => instance;

  UserSession._internal() {
    init();
  }

  // flutter_secure_storage untuk enkripsi token di device
  static const _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static const _tokenKey = 'secure_token';

  String _name = 'Ratna Anindita';
  String _email = 'ratna.anindita@budaya.id';
  String _initials = 'RA';
  String? _photoUrl;
  String? _token;
  dynamic _userId;
  bool _isVerified = false;
  bool _isLoggedIn = false;
  bool _isInitialized = false;
  int _lastTabIndex = 0;

  String get name => _name;
  String get email => _email;
  String get userName => _name;
  String get userEmail => _email;
  String get initials => _initials;
  String? get photoUrl => _photoUrl;
  String? get token => _token;
  dynamic get userId => _userId;
  bool get isVerified => _isVerified;
  bool get isLoggedIn => _isLoggedIn;
  bool get isInitialized => _isInitialized;
  int get lastTabIndex => _lastTabIndex;

  /// Parse initials dynamically from user's name:
  /// Examples:
  /// - "n4yaaa" -> "N4" (single word, takes first 2 alphanumeric chars and uppercases)
  /// - "Aris Widiatmoko" -> "AW" (multiple words, takes first char of word 1 and word 2)
  /// - "Pengguna Google" -> "PG"
  /// - "Ratna Anindita" -> "RA"
  /// - "x" -> "X"
  static String parseInitials(String? name, {String fallback = 'RA'}) {
    if (name == null) return fallback;
    final cleaned = name.trim();
    if (cleaned.isEmpty) return fallback;

    // Split by any consecutive whitespace
    final parts =
        cleaned.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return fallback;

    if (parts.length == 1) {
      final word = parts[0];
      if (word.length >= 2) {
        return word.substring(0, 2).toUpperCase();
      }
      return word.toUpperCase();
    }

    final first = parts[0].isNotEmpty ? parts[0][0] : '';
    final second = parts[1].isNotEmpty ? parts[1][0] : '';
    final result = '$first$second'.toUpperCase();
    return result.isNotEmpty ? result : fallback;
  }

  /// Load session data asynchronously from SharedPreferences and FlutterSecureStorage
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedName = prefs.getString('userName');
      final savedEmail = prefs.getString('userEmail');
      final savedPhotoUrl = prefs.getString('userPhotoUrl');

      // Ambil token dari FlutterSecureStorage; fallback ke SharedPreferences jika migrasi
      String? savedToken;
      try {
        savedToken = await _secureStorage.read(key: _tokenKey);
      } catch (e) {
        debugPrint('[UserSession] SecureStorage read notice: $e');
      }
      savedToken ??= prefs.getString('token');

      final userStr = prefs.getString('user');

      String? resolvedName = savedName;
      String? resolvedEmail = savedEmail;
      String? resolvedPhotoUrl = savedPhotoUrl;
      dynamic resolvedUserId;
      bool resolvedIsVerified = false;

      if (userStr != null) {
        try {
          final userMap = jsonDecode(userStr);
          if (userMap is Map) {
            if (userMap['id'] != null) {
              resolvedUserId = userMap['id'];
            }
            if (userMap['is_verified'] != null) {
              resolvedIsVerified = userMap['is_verified'] == 1 ||
                  userMap['is_verified'] == true ||
                  userMap['is_verified'] == '1';
            }
            if ((resolvedName == null || resolvedName.trim().isEmpty) &&
                userMap['name'] != null) {
              resolvedName = userMap['name'].toString();
            }
            if ((resolvedEmail == null || resolvedEmail.trim().isEmpty) &&
                userMap['email'] != null) {
              resolvedEmail = userMap['email'].toString();
            }
            if ((resolvedPhotoUrl == null || resolvedPhotoUrl.trim().isEmpty) &&
                userMap['photoUrl'] != null) {
              resolvedPhotoUrl = userMap['photoUrl'].toString();
            }
          }
        } catch (_) {}
      }

      if (resolvedName != null && resolvedName.trim().isNotEmpty) {
        _name = resolvedName.trim();
        _initials = parseInitials(_name);
      }
      if (resolvedEmail != null && resolvedEmail.trim().isNotEmpty) {
        _email = resolvedEmail.trim();
      }
      if (resolvedPhotoUrl != null && resolvedPhotoUrl.trim().isNotEmpty) {
        _photoUrl = resolvedPhotoUrl.trim();
      }
      _userId = resolvedUserId;
      _isVerified = resolvedIsVerified;
      _token = savedToken;
      final savedIsLoggedIn = !kIsWeb && (prefs.getBool('is_logged_in') ?? false);
      _isLoggedIn = savedIsLoggedIn ||
          (savedToken != null && savedToken.isNotEmpty) ||
          (savedName != null && savedName.trim().isNotEmpty);
      if (kIsWeb) {
        final savedTab = SessionStorage.getItem('last_tab_index');
        _lastTabIndex = int.tryParse(savedTab ?? '') ?? 0;
      } else {
        _lastTabIndex = prefs.getInt('last_tab_index') ?? 0;
      }
      _isInitialized = true;
      notifyListeners();
    } catch (_) {
      _isInitialized = true;
    }
  }

  /// Store session on login (works for both standard login and Google Sign-In)
  Future<void> setUser({
    required String name,
    String? email,
    String? token,
    String? photoUrl,
    Map<String, dynamic>? rawUser,
  }) async {
    _name = name.trim();
    _initials = parseInitials(_name);
    if (email != null && email.trim().isNotEmpty) {
      _email = email.trim();
    }
    if (token != null) {
      _token = token;
    }
    final resolvedPhotoUrl = photoUrl ??
        rawUser?['photoUrl']?.toString() ??
        rawUser?['picture']?.toString();
    if (resolvedPhotoUrl != null && resolvedPhotoUrl.trim().isNotEmpty) {
      _photoUrl = resolvedPhotoUrl.trim();
    }
    if (rawUser != null) {
      if (rawUser['id'] != null) _userId = rawUser['id'];
      if (rawUser['is_verified'] != null) {
        _isVerified = rawUser['is_verified'] == 1 ||
            rawUser['is_verified'] == true ||
            rawUser['is_verified'] == '1';
      }
    }
    _isLoggedIn = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userName', _name);
      if (email != null && email.trim().isNotEmpty) {
        await prefs.setString('userEmail', _email);
      }
      if (_photoUrl != null && _photoUrl!.trim().isNotEmpty) {
        await prefs.setString('userPhotoUrl', _photoUrl!);
      }
      if (token != null) {
        try {
          await _secureStorage.write(key: _tokenKey, value: token);
        } catch (e) {
          debugPrint('[UserSession] SecureStorage write notice: $e');
        }
        if (!kIsWeb) {
          await prefs.setString('token', token);
        } else {
          await prefs.remove('token');
        }
      }
      if (!kIsWeb) {
        await prefs.setBool('is_logged_in', true);
      }
      if (rawUser != null) {
        await prefs.setString('user', jsonEncode(rawUser));
      } else {
        await prefs.setString(
          'user',
          jsonEncode({
            'name': _name,
            'email': _email,
            'role': 'user',
            if (_photoUrl != null) 'photoUrl': _photoUrl,
          }),
        );
      }
    } catch (_) {}
  }

  /// Update user profile name and/or email
  Future<void> updateUser(
      {required String name, String? email, String? photoUrl}) async {
    _name = name.trim();
    _initials = parseInitials(_name);
    if (email != null && email.trim().isNotEmpty) {
      _email = email.trim();
    }
    if (photoUrl != null && photoUrl.trim().isNotEmpty) {
      _photoUrl = photoUrl.trim();
    }
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userName', _name);
      if (email != null && email.trim().isNotEmpty) {
        await prefs.setString('userEmail', _email);
      }
      if (photoUrl != null && photoUrl.trim().isNotEmpty) {
        await prefs.setString('userPhotoUrl', _photoUrl!);
      }

      final userStr = prefs.getString('user');
      Map<String, dynamic> userMap = {};
      if (userStr != null) {
        try {
          userMap = Map<String, dynamic>.from(jsonDecode(userStr));
        } catch (_) {}
      }
      userMap['name'] = _name;
      if (email != null) userMap['email'] = _email;
      if (_photoUrl != null) userMap['photoUrl'] = _photoUrl;
      await prefs.setString('user', jsonEncode(userMap));
    } catch (_) {}
  }

  /// Store last active tab index (sessionStorage on Web, SharedPreferences on mobile)
  Future<void> setLastTabIndex(int index) async {
    _lastTabIndex = index;
    notifyListeners();
    try {
      if (kIsWeb) {
        SessionStorage.setItem('last_tab_index', index.toString());
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('last_tab_index', index);
      }
    } catch (_) {}
  }

  /// Clear session on logout
  Future<void> clearSession() async {
    _name = 'Ratna Anindita';
    _email = 'ratna.anindita@budaya.id';
    _initials = 'RA';
    _photoUrl = null;
    _token = null;
    _userId = null;
    _isVerified = false;
    _isLoggedIn = false;
    _lastTabIndex = 0;
    notifyListeners();

    try {
      try {
        await _secureStorage.delete(key: _tokenKey);
      } catch (e) {
        debugPrint('[UserSession] SecureStorage delete notice: $e');
      }
      if (kIsWeb) {
        SessionStorage.removeItem('last_tab_index');
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } catch (_) {}
  }
}
