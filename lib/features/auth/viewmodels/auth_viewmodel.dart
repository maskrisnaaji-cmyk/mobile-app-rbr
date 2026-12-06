import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mobile_app/core/services/user_session.dart';
import 'package:mobile_app/core/utils/session_storage.dart';
import 'package:mobile_app/features/auth/models/auth_user_model.dart';
import 'package:mobile_app/features/auth/repositories/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ViewModel untuk mengelola state dan alur bisnis autentikasi (Login, Register, Google Sign-In, Forgot Password)
class AuthViewModel extends ChangeNotifier {
  final AuthRepository _repository;

  bool _isLoading = false;
  bool _isGoogleLoading = false;
  String? _errorMessage;
  AuthUser? _currentUser;

  bool _isForgotPasswordSuccess = false;
  bool _isAccountVerified = false;
  String? _forgotPasswordRecipient;

  AuthViewModel({AuthRepository? repository})
      : _repository = repository ?? AuthRepositoryImpl();

  bool get isLoading => _isLoading;
  bool get isGoogleLoading => _isGoogleLoading;
  String? get errorMessage => _errorMessage;
  AuthUser? get currentUser => _currentUser;
  bool get isForgotPasswordSuccess => _isForgotPasswordSuccess;
  bool get isAccountVerified => _isAccountVerified;
  String? get forgotPasswordRecipient => _forgotPasswordRecipient;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void resetForgotPasswordState() {
    _isForgotPasswordSuccess = false;
    _isAccountVerified = false;
    _forgotPasswordRecipient = null;
    _errorMessage = null;
    notifyListeners();
  }

  static const String _authTokenKey = 'auth_token';
  static const String _authUserKey = 'auth_user';

  /// Simpan token dan data user ke SessionStorage untuk auto-login dalam sesi tab/aplikasi
  Future<void> _saveAuthSession(
    AuthUser? user,
    String? token, {
    String authProvider = 'manual',
  }) async {
    if (user == null) return;
    try {
      final effectiveToken = (token != null && token.isNotEmpty)
          ? token
          : (user.token ?? '');
      if (effectiveToken.isNotEmpty) {
        SessionStorage.setItem(_authTokenKey, effectiveToken);
      }
      final userMap = <String, dynamic>{
        ...(user.rawUser ??
            <String, dynamic>{
              if (user.id != null) 'id': user.id,
              'name': user.name,
              'email': user.email,
              if (user.phone != null) 'phone': user.phone,
              if (user.photoUrl != null) 'photoUrl': user.photoUrl,
              if (user.googleId != null) 'googleId': user.googleId,
            }),
        'authProvider': authProvider,
      };
      SessionStorage.setItem(_authUserKey, jsonEncode(userMap));
      SessionStorage.removeItem('last_nav_index');

      await UserSession.instance.setUser(
        name: user.name,
        email: user.email,
        photoUrl: user.photoUrl,
        token: effectiveToken,
        authProvider: authProvider,
        rawUser: userMap,
      );
    } catch (e) {
      debugPrint('[AuthViewModel] Gagal menyimpan sesi auto-login: $e');
    }
  }

  /// Cek sesi tersimpan di UserSession / SessionStorage dan pulihkan state login
  Future<bool> tryAutoLogin() async {
    try {
      if (!kIsWeb && UserSession.instance.isLoggedIn) {
        final session = UserSession.instance;
        _currentUser = AuthUser(
          id: session.userId?.toString(),
          name: session.name,
          email: session.email,
          photoUrl: session.photoUrl,
          token: session.token,
        );
        notifyListeners();
        return true;
      }

      final token = SessionStorage.getItem(_authTokenKey);
      final userJson = SessionStorage.getItem(_authUserKey);

      if (token == null || token.isEmpty || userJson == null || userJson.isEmpty) {
        return false;
      }

      final decoded = jsonDecode(userJson);
      if (decoded is! Map<String, dynamic>) {
        return false;
      }

      final restoredUser = AuthUser.fromJson(decoded, token: token);
      _currentUser = restoredUser;

      await UserSession.instance.setUser(
        name: restoredUser.name,
        email: restoredUser.email,
        photoUrl: restoredUser.photoUrl,
        token: token,
        authProvider: decoded['authProvider']?.toString() ?? 'manual',
        rawUser: decoded,
      );

      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('[AuthViewModel] Gagal memulihkan sesi auto-login: $e');
      return false;
    }
  }

  /// Hapus sesi auto-login saat logout
  Future<void> logout() async {
    _currentUser = null;
    try {
      SessionStorage.removeItem(_authTokenKey);
      SessionStorage.removeItem(_authUserKey);
      SessionStorage.removeItem('last_nav_index');

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_authTokenKey);
      await prefs.remove(_authUserKey);
      await prefs.remove('last_nav_index');
    } catch (e) {
      debugPrint('[AuthViewModel] Gagal menghapus sesi auto-login: $e');
    }
    await UserSession.instance.clearSession();
    notifyListeners();
  }

  /// Eksekusi alur login email & password
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _repository.login(
        email: email.trim().toLowerCase(),
        password: password,
      );
      _currentUser = response.user;
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
      await _saveAuthSession(
        response.user,
        response.token,
        authProvider: 'manual',
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Eksekusi alur registrasi pengguna baru
  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _repository.register(
        name: name,
        email: email.trim().toLowerCase(),
        phone: phone,
        password: password,
      );
      final effectiveName = (response.user?.name.trim().isNotEmpty ?? false)
          ? response.user!.name.trim()
          : name.trim();
      final effectiveEmail = (response.user?.email.trim().isNotEmpty ?? false)
          ? response.user!.email.trim()
          : email.trim().toLowerCase();
      final effectiveUser = response.user != null
          ? AuthUser(
              id: response.user!.id,
              name: effectiveName,
              email: effectiveEmail,
              phone: response.user!.phone ?? phone,
              photoUrl: response.user!.photoUrl,
              googleId: response.user!.googleId,
              token: response.user!.token ?? response.token,
              rawUser: {
                ...?response.user!.rawUser,
                'name': effectiveName,
                'email': effectiveEmail,
              },
            )
          : AuthUser(
              name: effectiveName,
              email: effectiveEmail,
              phone: phone,
              token: response.token,
            );
      _currentUser = effectiveUser;
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
      await _saveAuthSession(
        effectiveUser,
        response.token,
        authProvider: 'manual',
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Eksekusi alur masuk menggunakan Google
  Future<bool> loginWithGoogle() async {
    if (_isGoogleLoading || _isLoading) return false;

    _isGoogleLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final GoogleIdentity? googleUser;
      try {
        googleUser = await _repository.signInWithGoogleSdk();
      } on GoogleSignInException catch (e) {
        if (e.code == GoogleSignInExceptionCode.canceled) {
          _isGoogleLoading = false;
          notifyListeners();
          return false;
        }
        rethrow;
      }

      if (googleUser != null) {
        final response = await _repository.processGoogleBackendLogin(
          email: googleUser.email,
          name: googleUser.displayName,
          photoUrl: googleUser.photoUrl,
          googleId: googleUser.id,
        );
        _currentUser = response.user;
        await _saveAuthSession(
          response.user,
          response.token,
          authProvider: 'google',
        );
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Kendala saat masuk dengan Google: ${e.toString().replaceFirst("Exception: ", "")}';
      return false;
    } finally {
      _isGoogleLoading = false;
      notifyListeners();
    }
  }

  /// Eksekusi alur reset kata sandi
  Future<bool> forgotPassword(String identifier) async {
    _isLoading = true;
    _errorMessage = null;
    _isForgotPasswordSuccess = false;
    notifyListeners();

    try {
      await _repository.forgotPassword(identifier);
      _isForgotPasswordSuccess = true;
      _forgotPasswordRecipient = identifier;
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Tahap 1 Lupa Kata Sandi: Verifikasi kecocokan Email & No. Handphone
  Future<bool> verifyAccount(String email, String phone) async {
    _isLoading = true;
    _errorMessage = null;
    _isAccountVerified = false;
    notifyListeners();

    try {
      await _repository.verifyResetAccount(email.trim(), phone.trim());
      _isAccountVerified = true;
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Tahap 2 Lupa Kata Sandi: Simpan kata sandi baru secara langsung
  Future<bool> submitNewPassword({
    required String email,
    required String phone,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (newPassword.length < 6) {
      _errorMessage = 'Kata sandi baru minimal 6 karakter.';
      notifyListeners();
      return false;
    }

    if (newPassword != confirmPassword) {
      _errorMessage = 'Konfirmasi kata sandi baru tidak cocok.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.resetPasswordDirect(
        email.trim(),
        phone.trim(),
        newPassword,
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
