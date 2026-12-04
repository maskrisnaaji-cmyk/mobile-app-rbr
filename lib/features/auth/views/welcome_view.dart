import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/theme/colors.dart';
import 'package:mobile_app/features/auth/views/login_view.dart';

/// Halaman pembuka atmosferik sebelum pengguna masuk ke halaman login.
class WelcomeView extends StatelessWidget {
  const WelcomeView({super.key});

  static const Color _deepMaroon = Color(0xFF58131B);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _deepMaroon,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final heroHeight = (constraints.maxHeight * 0.52).clamp(240.0, 480.0);

          return Stack(
            children: [
              // Foto hero di bagian atas layar
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: heroHeight,
                child: Image.asset(
                  'assets/images/rbr_frontt.jpg',
                  fit: BoxFit.cover,
                  alignment: const Alignment(0.0, -0.15),
                ),
              ),

              // Overlay gradasi vertikal yang melebur mulus ke Deep Maroon
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: heroHeight + 24,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        _deepMaroon.withValues(alpha: 0.25),
                        _deepMaroon.withValues(alpha: 0.12),
                        _deepMaroon.withValues(alpha: 0.65),
                        _deepMaroon,
                      ],
                      stops: const [0.0, 0.35, 0.75, 1.0],
                    ),
                  ),
                ),
              ),

              // Konten utama responsif
              SafeArea(
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight -
                          MediaQuery.of(context).padding.top -
                          MediaQuery.of(context).padding.bottom,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 20,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Ruang untuk foto fasad di bagian atas
                            SizedBox(
                              height: (constraints.maxHeight * 0.30)
                                  .clamp(140.0, 260.0),
                            ),

                            // Emblem Logo RBR
                            Hero(
                              tag: 'rbr-brand-logo',
                              child: Container(
                                width: 70,
                                height: 70,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _deepMaroon,
                                  border: Border.all(
                                    color: const Color(0xFFD8B25A),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.3),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    'assets/images/rbr_front.jpeg',
                                    width: 70,
                                    height: 70,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.other_houses,
                                      color: Color(0xFFD8B25A),
                                      size: 32,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            Expanded(
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0.0, end: 1.0),
                                duration: const Duration(milliseconds: 550),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, child) {
                                  return Opacity(
                                    opacity: value,
                                    child: Transform.translate(
                                      offset: Offset(0, (1 - value) * 18),
                                      child: child,
                                    ),
                                  );
                                },
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    // EST. 2024 • NUSANTARA
                                    Text(
                                      'EST. 2024 • NUSANTARA',
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.plusJakartaSans(
                                        color: AppColors.goldLight,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 2.2,
                                      ),
                                    ),
                                    const SizedBox(height: 8),

                                    // Judul serif
                                    Text(
                                      'RUMAH BUDAYA RATNA',
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.playfairDisplay(
                                        color: AppColors.cream,
                                        fontSize: 28,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.2,
                                        height: 1.15,
                                      ),
                                    ),
                                    const SizedBox(height: 8),

                                    // Subjudul
                                    Text(
                                      'LITERASI • AGENDA BUDAYA • KEDAI KOPI',
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.plusJakartaSans(
                                        color: AppColors.goldLight.withValues(
                                          alpha: 0.9,
                                        ),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 1.4,
                                      ),
                                    ),
                                    const SizedBox(height: 16),

                                    // Deskripsi 3 baris
                                    Text(
                                      'Ruang temu hangat bagi pencinta sastra, '
                                      'pelestari seni tradisi, dan penikmat seduhan '
                                      'kopi nusantara dalam satu atap budaya.',
                                      textAlign: TextAlign.center,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.plusJakartaSans(
                                        color: AppColors.cream.withValues(
                                          alpha: 0.85,
                                        ),
                                        fontSize: 13.5,
                                        height: 1.55,
                                      ),
                                    ),
                                    const SizedBox(height: 20),

                                    // 3 Pill Kategori
                                    const Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        _CategoryPill(label: 'Pustaka Naskah'),
                                        _CategoryPill(label: 'Lokakarya Seni'),
                                        _CategoryPill(label: 'Kedai Seduh'),
                                      ],
                                    ),

                                    const Spacer(),
                                    const SizedBox(height: 24),

                                    // Tombol pil krem "MULAI MELANGKAH"
                                    SizedBox(
                                      width: double.infinity,
                                      height: 52,
                                      child: ElevatedButton(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute<void>(
                                              builder: (_) => const LoginView(),
                                            ),
                                          );
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.cream,
                                          foregroundColor: _deepMaroon,
                                          elevation: 4,
                                          shadowColor: Colors.black.withValues(
                                            alpha: 0.35,
                                          ),
                                          shape: const StadiumBorder(),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'JELAJAHI RUANG',
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 1.2,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            const Icon(
                                              Icons.arrow_forward_rounded,
                                              size: 20,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),

                                    // Footer italic
                                    Text(
                                      'Mewarisi Tradisi • Merawat Literasi',
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.playfairDisplay(
                                        color: AppColors.goldLight.withValues(
                                          alpha: 0.78,
                                        ),
                                        fontSize: 12.5,
                                        fontStyle: FontStyle.italic,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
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
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final String label;

  const _CategoryPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.goldLight.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          color: AppColors.cream.withValues(alpha: 0.92),
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
