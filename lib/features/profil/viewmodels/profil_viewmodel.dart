import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_app/core/config/api_config.dart';
import 'package:mobile_app/core/services/user_session.dart';
import 'package:mobile_app/features/profil/models/profil_model.dart';
import 'package:mobile_app/features/profil/repositories/profil_repository.dart';

/// ViewModel untuk mengelola seluruh state dan logika interaksi fitur Profil.
class ProfilViewModel extends ChangeNotifier {
  static final ProfilViewModel _instance = ProfilViewModel._internal();
  factory ProfilViewModel({ProfilRepository? repository}) => _instance;

  final ProfilRepository repository;

  ProfilViewModel._internal({ProfilRepository? repository})
      : repository = repository ?? ProfilRepositoryImpl() {
    UserSession.instance.addListener(_onSessionChanged);
    loadProfile();
  }

  UserProfileModel? _profile;
  UserProfileModel? get profile => _profile;

  String get userName {
    final profileName = _profile?.name.trim() ?? '';
    if (profileName.isNotEmpty) {
      return profileName;
    }
    final sessionName = UserSession.instance.userName.trim();
    if (sessionName.isNotEmpty) {
      return sessionName;
    }
    return '';
  }
  String get userEmail => _profile?.email ?? UserSession.instance.email;
  String? get photoUrl => _profile?.photoUrl ?? UserSession.instance.photoUrl;
  String get memberId => _profile?.memberId ?? _memberIdFromSession();
  int get borrowedBooksCount => _profile?.borrowedBooksCount ?? 0;
  int get culturalAgendasCount => _profile?.culturalAgendasCount ?? 0;
  int get koleksiSukaCount => _profile?.favoriteCollectionsCount ?? 0;
  int get ulasanCount => _profile?.reviewsCount ?? 0;
  List<Map<String, dynamic>> get borrowings => _profile?.borrowings ?? const [];
  List<Map<String, dynamic>> get favorites => _profile?.favorites ?? const [];
  List<Map<String, dynamic>> get reviews => _profile?.reviews ?? const [];
  List<Map<String, dynamic>> get orders => _profile?.orders ?? const [];
  List<Map<String, dynamic>> get tickets => _profile?.tickets ?? const [];
  double get avgRating => _profile?.avgRating ?? 0.0;
  int get totalLikes => _profile?.totalLikes ?? 0;

  String _memberIdFromSession() {
    final session = UserSession.instance;
    final id = session.userId?.toString().trim();
    if (id != null && id.isNotEmpty) return 'RBR-$id';
    final checksum = session.email.trim().toLowerCase().codeUnits.fold<int>(
          0,
          (sum, code) => (sum * 31 + code) % 1000000,
        );
    return 'RBR-${checksum.toString().padLeft(6, '0')}';
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;
  bool _isLoadingProfile = false;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  NotificationPreferencesModel _preferences =
      const NotificationPreferencesModel();
  NotificationPreferencesModel get preferences => _preferences;

  List<FaqItemModel> _faqs = [];
  List<FaqItemModel> get faqs => List.unmodifiable(_faqs);

  void _onSessionChanged() {
    loadProfile();
  }

  /// Memuat profil pengguna, preferensi, dan daftar FAQ dari repositori.
  Future<void> loadProfile() async {
    if (_isLoadingProfile) return;
    _isLoadingProfile = true;

    final activeEmail = UserSession.instance.email.trim().toLowerCase();
    if (_profile != null &&
        _profile!.email.trim().toLowerCase() != activeEmail) {
      _profile = null;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await repository.getUserProfile();
      if (_profile != null) {
        final fetchedName = _profile!.name.trim();
        final fetchedEmail = _profile!.email.trim();
        if (fetchedName.isNotEmpty || fetchedEmail.isNotEmpty) {
          await UserSession.instance.updateUser(
            name: fetchedName.isNotEmpty
                ? fetchedName
                : UserSession.instance.userName,
            email: fetchedEmail.isNotEmpty ? fetchedEmail : null,
            photoUrl: _profile!.photoUrl,
          );
        }
      }
      _faqs = repository.getFaqList();
      _preferences = repository.getNotificationPreferences();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      _isLoadingProfile = false;
      notifyListeners();
    }
  }

  Future<void> toggleFavorite(dynamic book) async {
    final email = UserSession.instance.email.trim();
    final bookId = book?.id?.toString() ?? '';
    if (email.isEmpty || bookId.isEmpty) return;

    try {
      await http.post(
        Uri.parse('${ApiConfig.baseUrl}/users/favorites/toggle'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'bookId': bookId,
        }),
      );
      await loadProfile();
    } catch (_) {}
  }

  /// Memilih foto dari galeri dan memperbarui profil pengguna.
  Future<bool> pickProfilePhoto({
    required BuildContext context,
    ImagePicker? picker,
  }) async {
    try {
      final imagePicker = picker ?? ImagePicker();
      final selected = await imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (selected == null) return false;
      if (!context.mounted) return false;

      final cropped = await ImageCropper().cropImage(
        sourcePath: selected.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 90,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Atur Foto Profil',
            toolbarColor: const Color(0xFF5B1B14),
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: const Color(0xFF8B261D),
            lockAspectRatio: true,
          ),
          IOSUiSettings(
            title: 'Atur Foto Profil',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
          ),
          WebUiSettings(
            context: context,
            presentStyle: WebPresentStyle.dialog,
          ),
        ],
      );
      if (cropped == null) return false;

      await updateProfile(
        name: userName,
        photoUrl: cropped.path,
      );
      return true;
    } catch (e) {
      _errorMessage = 'Foto profil tidak dapat dipilih: $e';
      notifyListeners();
      return false;
    }
  }

  /// Memperbarui nama, email, atau foto profil pengguna.
  Future<bool> updateProfile({
    required String name,
    String? email,
    String? photoUrl,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await repository.updateProfile(
        name: name,
        email: email,
        photoUrl: photoUrl,
      );
      final updatedName = UserSession.instance.userName.trim().isNotEmpty
          ? UserSession.instance.userName.trim()
          : name.trim();
      final updatedEmail = UserSession.instance.email.trim().isNotEmpty
          ? UserSession.instance.email.trim()
          : (email?.trim() ?? _profile?.email ?? '');
      if (_profile != null) {
        _profile = _profile!.copyWith(
          name: updatedName,
          email: updatedEmail,
          initials: UserSession.parseInitials(updatedName),
          photoUrl: photoUrl ?? _profile!.photoUrl,
        );
        notifyListeners();
      }
      _profile = await repository.getUserProfile();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Proses keluar akun (logout) dan menghapus sesi.
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await repository.logout();
      await UserSession.instance.clearSession();
      _profile = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Memperbarui kata sandi akun pengguna.
  Future<bool> changePassword({
    required String newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await repository.changePassword(
        newPassword: newPassword,
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Toggle preferensi notifikasi jatuh tempo buku.
  void setNotifLoanDue(bool val) {
    _preferences = _preferences.copyWith(notifLoanDue: val);
    repository.saveNotificationPreferences(_preferences);
    notifyListeners();
  }

  /// Toggle preferensi notifikasi agenda & lokakarya.
  void setNotifWorkshopAgenda(bool val) {
    _preferences = _preferences.copyWith(notifWorkshopAgenda: val);
    repository.saveNotificationPreferences(_preferences);
    notifyListeners();
  }

  /// Toggle preferensi kabar kuratorial pustaka.
  void setNotifCuratorArticles(bool val) {
    _preferences = _preferences.copyWith(notifCuratorArticles: val);
    repository.saveNotificationPreferences(_preferences);
    notifyListeners();
  }

  /// Toggle preferensi pemberitahuan via WhatsApp.
  void setNotifWhatsapp(bool val) {
    _preferences = _preferences.copyWith(notifWhatsapp: val);
    repository.saveNotificationPreferences(_preferences);
    notifyListeners();
  }

  /// Toggle preferensi privasi ulasan publik.
  void setPublicReviewProfile(bool val) {
    _preferences = _preferences.copyWith(publicReviewProfile: val);
    repository.saveNotificationPreferences(_preferences);
    notifyListeners();
  }
}
