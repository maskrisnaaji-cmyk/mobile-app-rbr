import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_app/core/config/api_config.dart';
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

  String _name = '';
  String _email = '';
  String _authProvider = '';
  String _initials = '';
  String? _photoUrl;
  String? _token;
  dynamic _userId;
  bool _isVerified = false;
  bool _isLoggedIn = false;
  bool _isInitialized = false;
  int _lastTabIndex = 0;

  String get name => userName;
  String get email => userEmail;
  String get userName {
    if (_name.isNotEmpty) return _name;
    if (kIsWeb) {
      return SessionStorage.getItem('userName') ?? '';
    }
    return _name;
  }

  String get userEmail {
    if (_email.isNotEmpty) return _email;
    if (kIsWeb) {
      return SessionStorage.getItem('userEmail') ?? '';
    }
    return _email;
  }
  String get authProvider {
    if (_authProvider.isNotEmpty) return _authProvider;
    if (kIsWeb) {
      return SessionStorage.getItem('authProvider') ?? '';
    }
    return _authProvider;
  }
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

  static bool parseIsVerified(dynamic value) {
    if (value == true || value == 1) return true;
    final normalized = (value ?? '').toString().trim().toLowerCase();
    return normalized == '1' ||
        normalized == 'true' ||
        normalized == 'verified' ||
        normalized == 'terverifikasi';
  }

  /// Sync verification status from backend MySQL and update local cache
  Future<bool> refreshVerificationStatus() async {
    if (!_isInitialized) {
      await init();
    }

    try {
      Map<String, dynamic>? fetchedUser;
      final ts = DateTime.now().millisecondsSinceEpoch.toString();

      if (_token != null && _token!.trim().isNotEmpty) {
        try {
          final uri = Uri.parse('${ApiConfig.baseUrl}/users/profile')
              .replace(queryParameters: {'_ts': ts});
          final response = await http.get(
            uri,
            headers: {'Authorization': 'Bearer $_token'},
          ).timeout(const Duration(seconds: 4));

          if (response.statusCode == 200) {
            final decoded = jsonDecode(response.body);
            if (decoded is Map<String, dynamic>) {
              fetchedUser = decoded;
            }
          }
        } catch (_) {}
      }

      if (fetchedUser == null &&
          (_email.trim().isNotEmpty || _userId != null)) {
        try {
          final query = <String, String>{'_ts': ts};
          if (_email.trim().isNotEmpty) {
            query['email'] = _email.trim();
          } else if (_userId != null) {
            query['userId'] = _userId.toString();
          }
          final uri = Uri.parse('${ApiConfig.baseUrl}/users/realtime-profile')
              .replace(queryParameters: query);
          final response =
              await http.get(uri).timeout(const Duration(seconds: 4));

          if (response.statusCode == 200) {
            final decoded = jsonDecode(response.body);
            if (decoded is Map<String, dynamic> && decoded['user'] is Map) {
              fetchedUser = Map<String, dynamic>.from(decoded['user'] as Map);
            }
          }
        } catch (_) {}
      }

      if (fetchedUser != null) {
        final rawVerified = fetchedUser.containsKey('is_verified')
            ? fetchedUser['is_verified']
            : fetchedUser['verified'];
        final freshVerified = parseIsVerified(rawVerified);

        if (fetchedUser['id'] != null) {
          _userId = fetchedUser['id'];
        }
        final fetchedName = fetchedUser['name']?.toString().trim() ?? '';
        if (fetchedName.isNotEmpty) {
          _name = fetchedName;
          _initials = parseInitials(fetchedName);
        }
        if (fetchedUser['email'] != null &&
            fetchedUser['email'].toString().trim().isNotEmpty) {
          _email = fetchedUser['email'].toString().trim();
        }
        _isVerified = freshVerified;
        notifyListeners();

        try {
          final prefs = await SharedPreferences.getInstance();
          final existingStr = prefs.getString('user');
          Map<String, dynamic> userMap = {};
          if (existingStr != null && existingStr.isNotEmpty) {
            final parsed = jsonDecode(existingStr);
            if (parsed is Map) {
              userMap = Map<String, dynamic>.from(parsed);
            }
          }
          if (_userId != null) userMap['id'] = _userId;
          if (_name.isNotEmpty) userMap['name'] = _name;
          if (_email.isNotEmpty) userMap['email'] = _email;
          userMap['is_verified'] = freshVerified ? 1 : 0;
          await prefs.setString('user', jsonEncode(userMap));
        } catch (_) {}
      }
    } catch (_) {}

    return _isVerified;
  }

  /// Load session data asynchronously from SharedPreferences and FlutterSecureStorage
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedName = prefs.getString('userName');
      final savedEmail = prefs.getString('userEmail');
      final savedAuthProvider = prefs.getString('authProvider');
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
      String? resolvedAuthProvider = savedAuthProvider;
      if (kIsWeb) {
        if (resolvedName == null || resolvedName.trim().isEmpty) {
          resolvedName = SessionStorage.getItem('userName');
        }
        if (resolvedEmail == null || resolvedEmail.trim().isEmpty) {
          resolvedEmail = SessionStorage.getItem('userEmail');
        }
        if (resolvedAuthProvider == null || resolvedAuthProvider.trim().isEmpty) {
          resolvedAuthProvider = SessionStorage.getItem('authProvider');
        }
      }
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
              resolvedIsVerified = parseIsVerified(userMap['is_verified']);
            }
            if ((resolvedName == null || resolvedName.trim().isEmpty) &&
                userMap['name'] != null) {
              resolvedName = userMap['name'].toString();
            }
            if ((resolvedEmail == null || resolvedEmail.trim().isEmpty) &&
                userMap['email'] != null) {
              resolvedEmail = userMap['email'].toString();
            }
            if ((resolvedAuthProvider == null ||
                    resolvedAuthProvider.trim().isEmpty) &&
                userMap['authProvider'] != null) {
              resolvedAuthProvider = userMap['authProvider'].toString();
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
      if (resolvedAuthProvider != null &&
          resolvedAuthProvider.trim().isNotEmpty) {
        _authProvider = resolvedAuthProvider.trim();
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
    String authProvider = 'manual',
    Map<String, dynamic>? rawUser,
  }) async {
    _name = name.trim();
    _initials = parseInitials(_name);
    if (email != null && email.trim().isNotEmpty) {
      _email = email.trim();
    }
    if (authProvider.trim().isNotEmpty) {
      _authProvider = authProvider.trim();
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
        _isVerified = parseIsVerified(rawUser['is_verified']);
      }
    }
    _isLoggedIn = true;
    notifyListeners();

    try {
      if (kIsWeb) {
        SessionStorage.setItem('userName', _name);
        if (_email.isNotEmpty) {
          SessionStorage.setItem('userEmail', _email);
        }
        if (_authProvider.isNotEmpty) {
          SessionStorage.setItem('authProvider', _authProvider);
        }
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userName', _name);
      if (email != null && email.trim().isNotEmpty) {
        await prefs.setString('userEmail', _email);
      }
      if (_authProvider.isNotEmpty) {
        await prefs.setString('authProvider', _authProvider);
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
      if (kIsWeb) {
        SessionStorage.setItem('userName', _name);
        if (_email.isNotEmpty) {
          SessionStorage.setItem('userEmail', _email);
        }
        if (_authProvider.isNotEmpty) {
          SessionStorage.setItem('authProvider', _authProvider);
        }
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userName', _name);
      if (email != null && email.trim().isNotEmpty) {
        await prefs.setString('userEmail', _email);
      }
      if (_authProvider.isNotEmpty) {
        await prefs.setString('authProvider', _authProvider);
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
    _name = '';
    _email = '';
    _authProvider = '';
    _initials = '';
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
        SessionStorage.removeItem('userName');
        SessionStorage.removeItem('userEmail');
        SessionStorage.removeItem('authProvider');
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } catch (_) {}
  }
}
