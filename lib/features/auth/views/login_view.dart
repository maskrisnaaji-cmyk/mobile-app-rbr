import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/di/injection.dart';
import 'package:mobile_app/core/theme/colors.dart';
import 'package:mobile_app/core/utils/app_validator.dart';
import 'package:mobile_app/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:mobile_app/features/auth/views/forgot_password_view.dart';
import 'package:mobile_app/features/auth/views/register_view.dart';
import 'package:mobile_app/features/auth/widgets/auth_success_dialog.dart';
import 'package:mobile_app/features/auth/widgets/auth_text_field.dart';
import 'package:mobile_app/features/auth/widgets/google_sign_in_button.dart';

class LoginView extends StatefulWidget {
  final AuthViewModel? viewModel;

  const LoginView({super.key, this.viewModel});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  late final AuthViewModel _viewModel;
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _viewModel = widget.viewModel ?? AppInjection.createAuthViewModel();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_viewModel.isLoading || _viewModel.isGoogleLoading) return;
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    final success = await _viewModel.login(email, password);

    if (!mounted) return;

    if (success) {
      await showAuthSuccessDialog(
        context: context,
        userName: _viewModel.currentUser?.name,
      );
    }
  }

  Future<void> _handleGoogleSignIn() async {
    if (_viewModel.isGoogleLoading || _viewModel.isLoading) return;

    final success = await _viewModel.loginWithGoogle();

    if (!mounted) return;

    if (success) {
      await showAuthSuccessDialog(
        context: context,
        userName: _viewModel.currentUser?.name,
      );
    } else if (_viewModel.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_viewModel.errorMessage!),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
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
                color: const Color(0xFFF5EFE6),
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
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Header Deep Maroon
                      Container(
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          color: Color(0xFF58131B),
                          borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(32),
                          ),
                        ),
                        child: SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 56),
                            child: Column(
                              children: [
                                // Baris atas: tombol kembali & pill badge EST. 2024
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Material(
                                      color: Colors.white.withValues(alpha: 0.14),
                                      shape: const CircleBorder(),
                                      child: InkWell(
                                        customBorder: const CircleBorder(),
                                        onTap: () => Navigator.maybePop(context),
                                        child: const Padding(
                                          padding: EdgeInsets.all(8),
                                          child: Icon(
                                            Icons.arrow_back_ios_new_rounded,
                                            size: 16,
                                            color: Color(0xFFFAF6F0),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: const Color(0xFFD8B25A).withValues(alpha: 0.45),
                                        ),
                                      ),
                                      child: Text(
                                        'EST. 2024',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1.2,
                                          color: const Color(0xFFD8B25A),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),

                                // Logo bulat asli RBR dengan Hero
                                Hero(
                                  tag: 'rbr-brand-logo',
                                  child: Container(
                                    width: 68,
                                    height: 68,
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
                                const SizedBox(height: 16),

                                // Judul Serif
                                Text(
                                  'Selamat Datang di',
                                  style: GoogleFonts.playfairDisplay(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFFFAF6F0),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Rumah Budaya Ratna',
                                  style: GoogleFonts.playfairDisplay(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    fontStyle: FontStyle.italic,
                                    color: const Color(0xFFFAF6F0),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'LIBRARY CAFE • BOOKSHOP • FORTUNE TELLING',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.4,
                                    color: const Color(0xFFD8B25A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Kartu Mengambang Overlapping
                      Transform.translate(
                        offset: const Offset(0, -32),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 18),
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFDF9),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: const Color(0xFFD8B25A).withValues(alpha: 0.35),
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Ornamen garis horizontal emas pudar mengapit ikon wajik
                              Row(
                                children: [
                                  Expanded(
                                    child: Divider(
                                      color: const Color(0xFFD8B25A).withValues(alpha: 0.35),
                                      thickness: 1,
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 10),
                                    child: Icon(
                                      Icons.diamond,
                                      size: 8,
                                      color: Color(0xFFD8B25A),
                                    ),
                                  ),
                                  Expanded(
                                    child: Divider(
                                      color: const Color(0xFFD8B25A).withValues(alpha: 0.35),
                                      thickness: 1,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),

                        // Form Validator untuk Email & Password
                        Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AuthTextField(
                                label: 'Email / No. Handphone',
                                hintText: 'Contoh: user@rbr.com',
                                controller: _emailController,
                                prefixIcon: Icons.email_outlined,
                                enabled: !_viewModel.isLoading,
                                errorText: _viewModel.errorMessage != null ? '' : null,
                                onChanged: (_) => _viewModel.clearError(),
                                validator: AppValidator.validateEmail,
                              ),
                              const SizedBox(height: 14),

                              AuthTextField(
                                label: 'Kata Sandi',
                                hintText: '••••••••',
                                controller: _passwordController,
                                prefixIcon: Icons.lock_outline,
                                obscureText: _obscurePassword,
                                enabled: !_viewModel.isLoading,
                                errorText: _viewModel.errorMessage,
                                onChanged: (_) => _viewModel.clearError(),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Kata sandi tidak boleh kosong';
                                  }
                                  return null;
                                },
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                    size: 18,
                                    color: AppColors.textMuted,
                                  ),
                                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                ),
                              ),

                              // Lupa Kata Sandi
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const ForgotPasswordView(),
                                      ),
                                    );
                                  },
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    'Lupa Kata Sandi?',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.maroon,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Tombol Masuk
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: (_viewModel.isLoading || _viewModel.isGoogleLoading)
                                      ? null
                                      : _handleLogin,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF58131B),
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor: const Color(0xFF58131B).withValues(alpha: 0.6),
                                    disabledForegroundColor: Colors.white70,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    elevation: 2,
                                  ),
                                  child: _viewModel.isLoading
                                      ? const Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            ),
                                            SizedBox(width: 10),
                                            Text(
                                              'MEMPROSES...',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                letterSpacing: 1,
                                              ),
                                            ),
                                          ],
                                        )
                                      : Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'MASUK',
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
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Divider
                        Row(
                          children: [
                            const Expanded(child: Divider(color: AppColors.border)),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Text(
                                'atau masuk dengan',
                                style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppColors.textMuted),
                              ),
                            ),
                            const Expanded(child: Divider(color: AppColors.border)),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Masuk dengan Google
                        GoogleSignInButton(
                          onPressed: _handleGoogleSignIn,
                          isLoading: _viewModel.isGoogleLoading,
                        ),
                        const SizedBox(height: 24),

                        // Link ke Halaman Daftar
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Belum punya akun? ',
                              style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textMuted),
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const RegisterView()),
                                );
                              },
                              child: Text(
                                'Daftar',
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

                      // Footer kecil terpusat
                      Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.auto_stories_outlined,
                              size: 14,
                              color: Color(0xFFD8B25A),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Menjaga Warisan & Literasi Nusantara',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                color: const Color(0xFF8C7A6B),
                              ),
                            ),
                          ],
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
