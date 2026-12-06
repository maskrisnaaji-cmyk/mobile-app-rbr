import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/di/injection.dart';
import 'package:mobile_app/core/theme/colors.dart';
import 'package:mobile_app/features/auth/viewmodels/auth_viewmodel.dart';

class ForgotPasswordView extends StatefulWidget {
  final AuthViewModel? viewModel;

  const ForgotPasswordView({super.key, this.viewModel});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  late final AuthViewModel _viewModel;
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  String? _verifiedPhone;

  @override
  void initState() {
    super.initState();
    _viewModel = widget.viewModel ?? AppInjection.createAuthViewModel();
    _viewModel.resetForgotPasswordState();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String _extractLocalPhoneDigits(String rawInput) {
    final cleaned = rawInput.trim().replaceAll(RegExp(r'[\s\-()]'), '');
    if (cleaned.isEmpty) return '';
    if (cleaned.startsWith('+62')) {
      return cleaned.substring(3);
    }
    if (cleaned.startsWith('62') && cleaned.length > 9) {
      return cleaned.substring(2);
    }
    if (cleaned.startsWith('0')) {
      return cleaned.substring(1);
    }
    return cleaned;
  }

  String _normalizePhoneForApi(String rawInput) {
    final localDigits = _extractLocalPhoneDigits(rawInput);
    if (localDigits.isEmpty) return '';
    return '0$localDigits';
  }

  Future<void> _handleVerifyAccount() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim();
    final localDigits = _extractLocalPhoneDigits(_phoneController.text);
    final normalizedPhone = _normalizePhoneForApi(_phoneController.text);

    var resolvedPhone = normalizedPhone;
    var success = await _viewModel.verifyAccount(email, normalizedPhone);

    // Fallback jika akun terdaftar lewat halaman Register tanpa awalan '0'
    if (!success &&
        mounted &&
        localDigits.isNotEmpty &&
        localDigits != normalizedPhone &&
        (_viewModel.errorMessage?.toLowerCase().contains('tidak ditemukan') ?? false)) {
      success = await _viewModel.verifyAccount(email, localDigits);
      if (success) {
        resolvedPhone = localDigits;
      }
    }

    if (!mounted) return;

    if (success) {
      _verifiedPhone = resolvedPhone;
    } else {
      _verifiedPhone = null;
      if (_viewModel.errorMessage != null) {
        _showErrorSnackBar(_viewModel.errorMessage!);
      }
    }
  }

  Future<void> _handleSaveNewPassword() async {
    if (!_formKey.currentState!.validate()) return;

    final phoneForReset = _verifiedPhone ?? _normalizePhoneForApi(_phoneController.text);
    final success = await _viewModel.submitNewPassword(
      email: _emailController.text.trim(),
      phone: phoneForReset,
      newPassword: _newPasswordController.text,
      confirmPassword: _confirmPasswordController.text,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF1B5E20),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          content: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Kata sandi berhasil diperbarui. Silakan masuk dengan kata sandi baru.',
                  style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
      Navigator.pop(context);
    } else if (_viewModel.errorMessage != null) {
      _showErrorSnackBar(_viewModel.errorMessage!);
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFFC62828),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
    bool isReadOnly = false,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        color: AppColors.textMuted.withValues(alpha: 0.7),
      ),
      filled: true,
      fillColor: isReadOnly ? const Color(0xFFF3EFEA) : const Color(0xFFFFFDF9),
      prefixIcon: Icon(
        prefixIcon,
        size: 18,
        color: const Color(0xFF5C1624),
      ),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFD8CFC2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFD8CFC2)),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFD8CFC2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFF5C1624), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Colors.red, width: 1.0),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final isAccountVerified = _viewModel.isAccountVerified;
        final errorMessage = _viewModel.errorMessage;
        final isLoading = _viewModel.isLoading;

        return Scaffold(
          backgroundColor: const Color(0xFF1E1C1A),
          body: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF5ED),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 25,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: Scaffold(
                backgroundColor: const Color(0xFFF5EFE6),
                body: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Atas Editorial Nusantara (Marun Gelap)
                      Container(
                        decoration: const BoxDecoration(
                          color: Color(0xFF5C1624),
                          borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(32),
                          ),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 56),
                        child: SafeArea(
                          bottom: false,
                          child: Column(
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Tooltip(
                                  message: 'Kembali',
                                  child: InkWell(
                                    onTap: () => Navigator.pop(context),
                                    borderRadius: BorderRadius.circular(18),
                                    child: Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.15),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.arrow_back_rounded,
                                        size: 18,
                                        color: Color(0xFFFAF5ED),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Emblem Lingkaran Krim Berbingkai Emas
                              Hero(
                                tag: 'rbr-brand-logo',
                                child: Container(
                                  width: 68,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xFFFAF5ED),
                                    border: Border.all(
                                      color: const Color(0xFFD4A036),
                                      width: 2,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: Image.asset(
                                      'assets/images/rbr_front.jpeg',
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Judul Serif Dua Baris
                              Text(
                                'Atur Ulang',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.notoSerif(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFFFAF5ED),
                                  height: 1.15,
                                ),
                              ),
                              Text(
                                'Kata Sandi',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.notoSerif(
                                  fontSize: 24,
                                  fontStyle: FontStyle.italic,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFFFAF5ED),
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 8),

                              // Subjudul Emas Uppercase
                              Text(
                                'PEMULIHAN AKSES AKUN ANGGOTA',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.6,
                                  color: const Color(0xFFE3B95C),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Bagian Bawah: Kontainer Kartu Krim Menumpuk ke Atas Header
                      Transform.translate(
                        offset: const Offset(0, -28),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAF5ED),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: const Color(0xFFD4A036).withValues(alpha: 0.35),
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.06),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Ornamen Garis Tipis Emas dengan Belah Ketupat
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 36,
                                    height: 1,
                                    color: const Color(0xFFD4A036)
                                        .withValues(alpha: 0.55),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 10),
                                    child: Icon(
                                      Icons.diamond,
                                      size: 8,
                                      color: Color(0xFFD4A036),
                                    ),
                                  ),
                                  Container(
                                    width: 36,
                                    height: 1,
                                    color: const Color(0xFFD4A036)
                                        .withValues(alpha: 0.55),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),

                              // Teks Bantu
                              Text(
                                isAccountVerified
                                    ? 'Akun Anda telah terverifikasi. Silakan buat kata sandi baru untuk akun Rumah Budaya Ratna Anda.'
                                    : 'Masukkan Email dan Nomor Telepon yang terdaftar di akun Rumah Budaya Ratna Anda untuk verifikasi.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 24),

                        // Banner Info Akun Terverifikasi (Tahap 2)
                        if (isAccountVerified)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 18),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFA5D6A7)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.verified_user_rounded, color: Color(0xFF2E7D32), size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Akun terverifikasi! Silakan masukkan kata sandi baru.',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF1B5E20),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // Notifikasi Error (jika ada)
                        if (errorMessage != null)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 20),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFEBEE),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFFFCDD2)),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.error_outline_rounded, color: Color(0xFFC62828), size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    errorMessage,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11.5,
                                      color: const Color(0xFFB71C1C),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // Form 2 Tahap
                        Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Input Email
                              Text(
                                'Email',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF2D1E1B),
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                enabled: !isLoading && !isAccountVerified,
                                readOnly: isAccountVerified,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  color: const Color(0xFF2D1E1B),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Email wajib diisi';
                                  }
                                  if (!value.contains('@')) {
                                    return 'Format email tidak valid';
                                  }
                                  return null;
                                },
                                decoration: _buildInputDecoration(
                                  hintText: 'Contoh: aris@gmail.com',
                                  prefixIcon: Icons.email_outlined,
                                  isReadOnly: isAccountVerified,
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Input Nomor Telepon
                              Text(
                                'Nomor Telepon',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF2D1E1B),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    height: 48,
                                    padding: const EdgeInsets.symmetric(horizontal: 14),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: isAccountVerified
                                          ? const Color(0xFFF3EFEA)
                                          : const Color(0xFFFFFDF9),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: const Color(0xFFD8CFC2),
                                      ),
                                    ),
                                    child: Text(
                                      '+62',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF2D1E1B),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _phoneController,
                                      keyboardType: TextInputType.phone,
                                      enabled: !isLoading && !isAccountVerified,
                                      readOnly: isAccountVerified,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        color: const Color(0xFF2D1E1B),
                                      ),
                                      validator: (value) {
                                        if (value == null || value.trim().isEmpty) {
                                          return 'Nomor Telepon wajib diisi';
                                        }
                                        final digits = _extractLocalPhoneDigits(value);
                                        if (digits.length < 8) {
                                          return 'Format Nomor Telepon tidak valid';
                                        }
                                        return null;
                                      },
                                      decoration: _buildInputDecoration(
                                        hintText: '812-3456-7890',
                                        prefixIcon: Icons.phone_outlined,
                                        isReadOnly: isAccountVerified,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              // Tahap 2: Input Kata Sandi Baru & Konfirmasi
                              if (isAccountVerified) ...[
                                const SizedBox(height: 16),
                                Text(
                                  'Kata Sandi Baru',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF2D1E1B),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _newPasswordController,
                                  obscureText: _obscureNewPassword,
                                  enabled: !isLoading,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    color: const Color(0xFF2D1E1B),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Kata sandi baru wajib diisi';
                                    }
                                    if (value.length < 6) {
                                      return 'Kata sandi minimal 6 karakter';
                                    }
                                    return null;
                                  },
                                  decoration: _buildInputDecoration(
                                    hintText: 'Minimal 6 karakter',
                                    prefixIcon: Icons.lock_outline_rounded,
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscureNewPassword
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        size: 18,
                                        color: const Color(0xFF5C1624),
                                      ),
                                      onPressed: () => setState(() => _obscureNewPassword = !_obscureNewPassword),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Konfirmasi Kata Sandi Baru',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF2D1E1B),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _confirmPasswordController,
                                  obscureText: _obscureConfirmPassword,
                                  enabled: !isLoading,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    color: const Color(0xFF2D1E1B),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Konfirmasi kata sandi wajib diisi';
                                    }
                                    if (value != _newPasswordController.text) {
                                      return 'Konfirmasi kata sandi tidak cocok';
                                    }
                                    return null;
                                  },
                                  decoration: _buildInputDecoration(
                                    hintText: 'Ulangi kata sandi baru',
                                    prefixIcon: Icons.lock_reset_rounded,
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscureConfirmPassword
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        size: 18,
                                        color: const Color(0xFF5C1624),
                                      ),
                                      onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                                    ),
                                  ),
                                ),
                              ],

                              const SizedBox(height: 24),

                              // Tombol Utama: Verifikasi Akun (Tahap 1) / Simpan Kata Sandi (Tahap 2)
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton(
                                  onPressed: isLoading
                                      ? null
                                      : (isAccountVerified ? _handleSaveNewPassword : _handleVerifyAccount),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF5C1624),
                                    foregroundColor: const Color(0xFFFAF5ED),
                                    disabledBackgroundColor:
                                        const Color(0xFF5C1624).withValues(alpha: 0.6),
                                    elevation: 1,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                  child: isLoading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            color: Color(0xFFFAF5ED),
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              isAccountVerified
                                                  ? 'SIMPAN KATA SANDI'
                                                  : 'VERIFIKASI AKUN',
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold,
                                                letterSpacing: 1,
                                                color: const Color(0xFFFAF5ED),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            const Icon(
                                              Icons.arrow_forward,
                                              size: 16,
                                              color: Color(0xFFFAF5ED),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Tautan Kembali: <- Kembali ke Halaman Masuk
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.arrow_back_rounded,
                                size: 14,
                                color: Color(0xFF5C1624),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Kembali ke Halaman Masuk',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF5C1624),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
