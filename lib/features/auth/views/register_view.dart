import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/di/injection.dart';
import 'package:mobile_app/core/theme/colors.dart';
import 'package:mobile_app/core/utils/app_validator.dart';
import 'package:mobile_app/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:mobile_app/features/auth/widgets/auth_success_dialog.dart';
import 'package:mobile_app/features/profil/viewmodels/profil_viewmodel.dart';

class RegisterView extends StatefulWidget {
  final AuthViewModel? viewModel;

  const RegisterView({super.key, this.viewModel});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  late final AuthViewModel _viewModel;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _agreeTerms = true;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _viewModel = widget.viewModel ?? AppInjection.createAuthViewModel();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_agreeTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Anda harus menyetujui Syarat & Ketentuan serta Kebijakan Privasi.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone =
        _phoneController.text.trim().replaceFirst(RegExp(r'^0+'), '');
    final password = _passwordController.text;

    final success = await _viewModel.register(
      name: name,
      email: email,
      phone: phone,
      password: password,
    );

    if (!mounted) return;

    if (success) {
      await ProfilViewModel().loadProfile();
      if (!mounted) return;
      await showAuthSuccessDialog(
        context: context,
        title: 'Akun Berhasil Dibuat!',
        userName: name,
        customMessage:
            'Selamat bergabung di Rumah Budaya Ratna, $name!\nAkun Anda telah aktif dan siap digunakan untuk menjelajahi kekayaan budaya dan literasi.',
      );
    } else if (_viewModel.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_viewModel.errorMessage!),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: const Color(0xFF1E1C1A),
          body: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 430),
              decoration: BoxDecoration(
                color: AppColors.cream,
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
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Deep Maroon Editorial Header
                        Container(
                          decoration: const BoxDecoration(
                            color: Color(0xFF58131B),
                            borderRadius: BorderRadius.vertical(
                              bottom: Radius.circular(32),
                            ),
                          ),
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 44),
                          child: SafeArea(
                            bottom: false,
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    InkWell(
                                      onTap: () => Navigator.maybePop(context),
                                      borderRadius: BorderRadius.circular(18),
                                      child: Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.15),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.arrow_back_rounded,
                                          size: 18,
                                          color: Color(0xFFFAF6F0),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.10),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: const Color(0xFFD8B25A)
                                              .withValues(alpha: 0.3),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.local_library_outlined,
                                            size: 13,
                                            color: Color(0xFFD8B25A),
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            'EST. 2024',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.8,
                                              color: const Color(0xFFD8B25A),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                Hero(
                                  tag: 'rbr-brand-logo',
                                  child: Container(
                                    width: 64,
                                    height: 64,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFFD8B25A),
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
                                Text(
                                  'Bergabung Bersama',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.notoSerif(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFFFAF6F0),
                                  ),
                                ),
                                Text(
                                  'Rumah Budaya Ratna',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.notoSerif(
                                    fontSize: 22,
                                    fontStyle: FontStyle.italic,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFFAF6F0),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'RUANG PRESERVASI & LITERASI NUSANTARA',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: const Color(0xFFD8B25A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Overlapping Form Card
                        Transform.translate(
                          offset: const Offset(0, -26),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 20),
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFDF9),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: const Color(0xFFD8B25A)
                                    .withValues(alpha: 0.35),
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
                                // Small ornamental divider
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 32,
                                      height: 1,
                                      color: const Color(0xFFD8B25A)
                                          .withValues(alpha: 0.45),
                                    ),
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 10),
                                      child: Icon(
                                        Icons.diamond,
                                        size: 8,
                                        color: Color(0xFFD8B25A),
                                      ),
                                    ),
                                    Container(
                                      width: 32,
                                      height: 1,
                                      color: const Color(0xFFD8B25A)
                                          .withValues(alpha: 0.45),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),

                          // Input Nama Lengkap
                          _buildInputLabel('Nama Lengkap'),
                          TextFormField(
                            controller: _nameController,
                            textCapitalization: TextCapitalization.words,
                            decoration: _inputDecoration('Contoh: Aris Widiatmoko', Icons.person_outline),
                            validator: AppValidator.validateName,
                          ),
                          const SizedBox(height: 14),

                          // Input Email
                          _buildInputLabel('Email'),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: _inputDecoration('Contoh: aris@gmail.com', Icons.email_outlined),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Email tidak boleh kosong';
                              }
                              if (!val.contains('@') || !val.contains('.')) {
                                return 'Format email tidak valid';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),

                          // Input No HP
                          _buildInputLabel('Nomor Telepon'),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFAF6F0),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: const Color(0xFFDFD5C9)),
                                ),
                                child: Text('+62', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold)),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextFormField(
                                  controller: _phoneController,
                                  keyboardType: TextInputType.phone,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    TextInputFormatter.withFunction(
                                      (oldValue, newValue) {
                                        final cleaned = newValue.text
                                            .replaceFirst(RegExp(r'^0+'), '');
                                        if (cleaned == newValue.text) {
                                          return newValue;
                                        }
                                        final removed =
                                            newValue.text.length - cleaned.length;
                                        final newOffset =
                                            (newValue.selection.baseOffset -
                                                    removed)
                                                .clamp(0, cleaned.length);
                                        return TextEditingValue(
                                          text: cleaned,
                                          selection: TextSelection.collapsed(
                                            offset: newOffset,
                                          ),
                                        );
                                      },
                                    ),
                                    LengthLimitingTextInputFormatter(12),
                                  ],
                                  decoration: _inputDecoration('812-3456-7890', Icons.phone_outlined),
                                  validator: (val) {
                                    final raw = val?.trim() ?? '';
                                    if (raw.isEmpty) {
                                      return AppValidator.validatePhone(val);
                                    }
                                    final digits = raw
                                        .replaceAll(RegExp(r'\D'), '')
                                        .replaceFirst(RegExp(r'^0+'), '');
                                    if (digits.length < 9) {
                                      return 'Nomor telepon minimal 9 digit';
                                    }
                                    if (digits.length > 12) {
                                      return 'Nomor telepon maksimal 12 digit';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Input Password
                          _buildInputLabel('Kata Sandi'),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              hintText: 'Minimal 6 karakter',
                              hintStyle: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textMuted),
                              prefixIcon: const Icon(Icons.lock_outline, size: 18, color: Color(0xFF58131B)),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                  size: 18,
                                  color: const Color(0xFF58131B),
                                ),
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                              ),
                              filled: true,
                              fillColor: const Color(0xFFFAF6F0),
                              contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFDFD5C9))),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFDFD5C9))),
                              errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Colors.red)),
                              focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Colors.red, width: 1.5)),
                            ),
                            validator: AppValidator.validatePassword,
                          ),
                          const SizedBox(height: 14),

                          // Terms Checkbox
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: Checkbox(
                                  value: _agreeTerms,
                                  activeColor: AppColors.maroon,
                                  onChanged: (val) => setState(() => _agreeTerms = val ?? false),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: RichText(
                                  text: TextSpan(
                                    style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppColors.textMuted),
                                    children: [
                                      const TextSpan(text: 'Saya menyetujui '),
                                      TextSpan(
                                        text: 'Syarat & Ketentuan',
                                        style: GoogleFonts.plusJakartaSans(color: AppColors.maroon, fontWeight: FontWeight.bold),
                                      ),
                                      const TextSpan(text: ' serta '),
                                      TextSpan(
                                        text: 'Kebijakan Privasi',
                                        style: GoogleFonts.plusJakartaSans(color: AppColors.maroon, fontWeight: FontWeight.bold),
                                      ),
                                      const TextSpan(text: ' Rumah Budaya Ratna.'),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Tombol Daftar
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _viewModel.isLoading ? null : _handleRegister,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.maroon,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: AppColors.maroon.withValues(alpha: 0.6),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                elevation: 2,
                              ),
                              child: _viewModel.isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.2,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          'DAFTAR SEKARANG',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 1,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(Icons.arrow_forward, size: 16),
                                      ],
                                    ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Navigasi Kembali ke Login
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Sudah punya akun? ',
                                style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textMuted),
                              ),
                              GestureDetector(
                                onTap: () => Navigator.pop(context),
                                child: Text(
                                  'Masuk',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.maroon,
                                  ),
                                ),
                              ),
                            ],
                          ),
                              ],
                            ),
                          ),
                        ),

                        // Footer
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.auto_stories_outlined,
                              size: 15,
                              color: Color(0xFFD8B25A),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Menjaga Warisan & Literasi Nusantara',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                color: const Color(0xFF5C4F49),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildInputLabel(String label) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: AppColors.textMain,
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle:
          GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textMuted),
      prefixIcon: Icon(icon, size: 18, color: const Color(0xFF58131B)),
      filled: true,
      fillColor: const Color(0xFFFAF6F0),
      contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFDFD5C9))),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFDFD5C9))),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.red)),
      focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.red, width: 1.5)),
    );
  }
}
